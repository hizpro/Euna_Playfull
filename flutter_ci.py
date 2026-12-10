#!/usr/bin/env python3
"""
flutter_ci.py - upload ke GitHub + build APK Flutter lewat GitHub Actions.
Taruh file ini di ROOT proyek Flutter (sejajar dengan pubspec.yaml), lalu:
python flutter_ci.py

Tanpa argumen, skrip menentukan sendiri apa yang perlu dilakukan:
- Proyek belum di-setup  -> setup CI + keystore + repo GitHub + upload pertama
- Proyek sudah di-setup  -> commit semua perubahan + push (update)

Setelah itu ia menawarkan menunggu build dan mengunduh APK-nya ke folder dist/.

Prasyarat (sekali saja per mesin):
- git (dan git config user.name / user.email sudah diisi)
- GitHub CLI (gh), sudah login:  gh auth login
- keytool (bagian dari JDK; Android Studio: folder jbr/bin)
- Python 3.8+ (tanpa pip install apa pun)

Perintah:
python flutter_ci.py                  # otomatis: setup / update (interaktif)
python flutter_ci.py -y               # sama, tanpa pertanyaan (pesan commit otomatis)
python flutter_ci.py up -m "pesan"    # commit semua + push (tambah --build untuk tunggu APK)
python flutter_ci.py build            # tunggu/unduh APK dari commit terakhir yang sudah di-push
python flutter_ci.py build --fresh    # paksa build baru untuk commit yang sama
python flutter_ci.py release v1.0.0   # buat tag -> GitHub Release berisi APK
python flutter_ci.py init [opsi]      # setup manual dengan opsi (lihat --help)
python flutter_ci.py doctor           # cek prasyarat

Keystore + password disimpan di ~/.flutter-ci/<nama_proyek>/ dan dipakai ulang.
BACKUP folder itu. Kalau hilang, update aplikasi tidak bisa ditandatangani
dengan key yang sama.
"""
import argparse
import base64
import getpass
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import time
import types
from pathlib import Path

# ---- Konfigurasi default (ubah sesuai kebutuhan) ---------------------------
HOME_DIR = Path.home() / ".flutter-ci"
WORKFLOW_FILE = "build-apk.yml"
DEFAULT_ORG = "HezekiahTeam"
DEFAULT_COUNTRY = "ID"
DEFAULT_ALIAS = "upload"
SCRIPT_NAME = Path(__file__).name
IGNORE_LINES = ["android/key.properties", "*.jks", "*.keystore", "/dist/", "__pycache__/"]
SENSITIVE_SUFFIXES = (".jks", ".keystore", ".p12", ".pem")
SENSITIVE_NAMES = ("key.properties", ".env", "credentials.json")

FLUTTER_GITIGNORE = """\
.dart_tool/
.packages
.pub-cache/
.pub/
/build/
.idea/
*.iml
.DS_Store
.flutter-plugins
.flutter-plugins-dependencies
**/android/.gradle
**/android/local.properties
**/android/**/GeneratedPluginRegistrant.java
**/ios/Pods/
"""

# ----------------------------------------------------------------------------
WORKFLOW_TEMPLATE = """\
# Dibuat oleh flutter_ci.py (Updated 2026-12-11)
name: Build APK
on:
  push:
    branches: [main, master]
    tags: ['v*']
  workflow_dispatch:

permissions:
  contents: write

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  build:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    steps:
      - name: Checkout
        uses: actions/checkout@v4
        with:
          fetch-depth: 1

      - name: Setup Java
        uses: actions/setup-java@v5
        with:
          distribution: temurin
          java-version: '17'

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
          __FLUTTER_VERSION__

      - name: Cache Gradle
        uses: actions/cache@v4
        with:
          path: |
            ~/.gradle/caches
            ~/.gradle/wrapper
          key: ${{ runner.os }}-gradle-${{ hashFiles('**/*.gradle*', '**/gradle-wrapper.properties') }}
          restore-keys: |
            ${{ runner.os }}-gradle-

      - name: Install dependencies
        run: flutter pub get

      - name: Patch flutter_inappwebview proguard
        run: |
          find ~/.pub-cache/hosted -name "build.gradle" -path "*/flutter_inappwebview_android-*" -exec sed -i 's/proguard-android\.txt/proguard-android-optimize.txt/g' {} \;
          echo "Patched flutter_inappwebview proguard config"

      - name: Run tests
        if: ${{ hashFiles('test/**') != '' }}
        run: flutter test

      - name: Siapkan signing
        env:
          KEYSTORE_BASE64: ${{ secrets.KEYSTORE_BASE64 }}
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
        run: |
          echo "$KEYSTORE_BASE64" | base64 --decode > android/app/upload-keystore.jks
          cat > android/key.properties <<EOF
          storePassword=$KEYSTORE_PASSWORD
          keyPassword=$KEY_PASSWORD
          keyAlias=$KEY_ALIAS
          storeFile=upload-keystore.jks
          EOF

      - name: Build APK
        run: flutter build apk --release --no-tree-shake-icons

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: app-release-apk
          path: build/app/outputs/flutter-apk/app-release.apk
          retention-days: 30

      - name: GitHub Release (saat push tag)
        if: startsWith(github.ref, 'refs/tags/v')
        uses: softprops/action-gh-release@v2
        with:
          files: build/app/outputs/flutter-apk/app-release.apk
"""

AAB_STEPS = """\
- name: Build AAB
  run: flutter build appbundle --release
- name: Upload AAB
  uses: actions/upload-artifact@v4
  with:
    name: app-release-aab
    path: build/app/outputs/bundle/release/app-release.aab
    retention-days: 30
"""

KTS_LOADER = """\
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
"""

KTS_SIGNING = """\
signingConfigs {
    create("release") {
        if (keystorePropertiesFile.exists()) {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
}
"""

GROOVY_LOADER = """\
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load