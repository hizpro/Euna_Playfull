#!/usr/bin/env bash
# build-apk.sh — Build the EUNA SAFE WORLD APK from source.
#
# This script installs Flutter + Android SDK + NDK if missing, then compiles
# the Flutter project into a release APK that you can install on an Android phone.
#
# Requirements:
#   - Linux x86_64 (or WSL on Windows)
#   - 15 GB free disk space (Flutter SDK + Android SDK + NDK + Gradle caches + build)
#   - 4 GB RAM
#   - curl, unzip, tar
#
# Usage:
#   chmod +x build-apk.sh
#   ./build-apk.sh
#
# Output:
#   build/app/outputs/flutter-apk/app-release.apk
#
# The APK is signed with a debug key by default (suitable for testing on your own phone).
# For production distribution, see the README for release keystore setup.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="${EUNA_BUILD_INSTALL_DIR:-$HOME/euna-build-tools}"
FLUTTER_DIR="$INSTALL_DIR/flutter"
ANDROID_DIR="$INSTALL_DIR/android-sdk"

echo "=========================================="
echo "  EUNA SAFE WORLD — APK Build Script"
echo "=========================================="
echo "Project: $PROJECT_DIR"
echo "Tools:   $INSTALL_DIR"
echo ""

# ---- 1. Install Flutter if missing ----
if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo "[1/6] Installing Flutter SDK 3.50.2..."
  mkdir -p "$INSTALL_DIR"
  cd "$INSTALL_DIR"
  curl -L -o flutter.tar.xz \
    https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.2-stable.tar.xz
  tar xf flutter.tar.xz
  rm flutter.tar.xz
  echo "  Flutter installed at $FLUTTER_DIR"
else
  echo "[1/6] Flutter already installed at $FLUTTER_DIR"
fi

export FLUTTER_HOME="$FLUTTER_DIR"
export PATH="$FLUTTER_DIR/bin:$PATH"

# ---- 2. Install Android SDK + NDK if missing ----
if [ ! -x "$ANDROID_DIR/cmdline-tools/latest/bin/sdkmanager" ]; then
  echo "[2/6] Installing Android SDK command-line tools..."
  mkdir -p "$ANDROID_DIR/cmdline-tools"
  cd "$ANDROID_DIR/cmdline-tools"
  curl -L -o cmd.zip \
    https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
  unzip -q cmd.zip
  mv cmdline-tools latest
  rm cmd.zip
  echo "  cmdline-tools installed"
else
  echo "[2/6] Android cmdline-tools already installed"
fi

export ANDROID_HOME="$ANDROID_DIR"
export ANDROID_SDK_ROOT="$ANDROID_DIR"
export PATH="$ANDROID_DIR/cmdline-tools/latest/bin:$ANDROID_DIR/platform-tools:$PATH"

# Accept licenses + install SDK components
echo "[3/6] Ensuring Android SDK platform 36 + build-tools 36 + NDK 28 are installed..."
yes | sdkmanager --licenses >/dev/null 2>&1 || true
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358" >/dev/null 2>&1 || true

# ---- 3. Configure Flutter ----
echo "[4/6] Configuring Flutter to use this Android SDK..."
flutter config --android-sdk "$ANDROID_DIR" >/dev/null 2>&1
export JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(which java)")")")"
echo "  JAVA_HOME=$JAVA_HOME"

# Accept Flutter Android licenses
yes | flutter doctor --android-licenses >/dev/null 2>&1 || true

# ---- 4. Pub get + Drift codegen ----
cd "$PROJECT_DIR"
echo "[5/6] flutter pub get + Drift code generation..."
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# Patch flutter_inappwebview proguard for AGP 9.x compat
INAPPWEBV=$(find "$HOME/.pub-cache" -path "*flutter_inappwebview_android-*/android/build.gradle" -not -path "*/example/*" 2>/dev/null | head -1)
if [ -n "$INAPPWEBV" ] && grep -q "proguard-android.txt" "$INAPPWEBV"; then
  sed -i 's|proguard-android.txt|proguard-android-optimize.txt|g' "$INAPPWEBV"
  echo "  Patched flutter_inappwebview proguard for AGP 9.x"
fi

# ---- 5. Build APK ----
echo "[6/6] Building release APK..."
flutter build apk --release

APK="$PROJECT_DIR/build/app/outputs/flutter-apk/app-release.apk"
if [ -f "$APK" ]; then
  SIZE=$(du -h "$APK" | awk '{print $1}')
  echo ""
  echo "=========================================="
  echo "  APK BUILD SUCCEEDED"
  echo "=========================================="
  echo "  File: $APK"
  echo "  Size: $SIZE"
  echo ""
  echo "  To install on your phone:"
  echo "    1. Enable 'Install unknown apps' for your file manager in Android Settings"
  echo "    2. Copy the APK to your phone"
  echo "    3. Open it and tap Install"
  echo "    OR"
  echo "    adb install $APK"
  echo ""
  echo "  Default Parent PIN: 1234"
  echo "=========================================="
else
  echo "BUILD FAILED — APK not found at expected location"
  exit 1
fi
