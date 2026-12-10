#!/usr/bin/env python3
"""
flutter_ci.py - Tool sederhana untuk upload Flutter ke GitHub + build APK otomatis.

Cara pakai:
  python flutter_ci.py

Script akan memandu Anda melalui 3 pilihan utama:
  1. Setup Project Baru  - Buat repo GitHub + CI + build APK pertama
  2. Update Project      - Commit perubahan + push + build APK
  3. Build APK Saja      - Build APK dari commit terakhir

Prasyarat:
  - git (sudah diinstall dan dikonfigurasi)
  - GitHub CLI (gh) - sudah login: gh auth login
  - keytool (dari JDK/Android Studio)
  - Python 3.8+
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
from pathlib import Path

# ---- Konfigurasi default ---------------------------------------------------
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

WORKFLOW_TEMPLATE = """\
# Dibuat oleh flutter_ci.py
name: Build APK
on:
  push:
    branches: [main, master]
    tags: ['v*']
  workflow_dispatch:

permissions:
  contents: write

jobs:
  build:
    runs-on: ubuntu-latest
    timeout-minutes: 30
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
          __FLUTTER_VERSION__

      - name: Install dependencies
        run: flutter pub get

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
        run: flutter build apk --release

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
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}
"""

GROOVY_SIGNING = """\
signingConfigs {
    release {
        if (keystorePropertiesFile.exists()) {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }
}
"""

# ---- Utility functions -----------------------------------------------------
def log(msg):
    print(f"    {msg}")

def step(msg):
    print(f"\n[*] {msg}")

def warn(msg):
    print(f"[!] {msg}")

def die(msg):
    print(f"\n[x] {msg}", file=sys.stderr)
    sys.exit(1)

def run(cmd, cwd=None, input=None, check=True, capture=True):
    r = subprocess.run(cmd, cwd=cwd, input=input, text=True, capture_output=capture)
    if check and r.returncode != 0:
        detail = (r.stderr or r.stdout or "").strip()
        die(f"Perintah gagal: {' '.join(map(str, cmd[:2]))}\n{detail}")
    return r

def git(root, *a, check=True):
    return run(["git", *a], cwd=root, check=check)

def ask_yes(question, default=True):
    suffix = "[Y/n]" if default else "[y/N]"
    ans = input(f"{question} {suffix} ").strip().lower()
    return default if not ans else ans.startswith("y")

def ask_text(question, default):
    return input(f"{question} [{default}] ").strip() or default

def ask_choice(question, choices, default=0):
    print(f"\n{question}")
    for i, choice in enumerate(choices, 1):
        marker = "→" if i - 1 == default else " "
        print(f"  {marker} {i}. {choice}")
    while True:
        ans = input(f"Pilihan [{default + 1}]: ").strip()
        if not ans:
            return default
        try:
            idx = int(ans) - 1
            if 0 <= idx < len(choices):
                return idx
        except ValueError:
            pass
        print("Pilihan tidak valid, coba lagi.")

def find_keytool():
    found = shutil.which("keytool")
    if found:
        return found
    java_home = os.environ.get("JAVA_HOME")
    if java_home:
        for name in ("keytool", "keytool.exe"):
            candidate = Path(java_home) / "bin" / name
            if candidate.exists():
                return str(candidate)
    return None

def check_tools(need_keytool=True, need_gh=True):
    ok = True
    missing = []
    
    if not shutil.which("git"):
        missing.append("git")
        ok = False
    
    if need_gh:
        if not shutil.which("gh"):
            missing.append("GitHub CLI (gh)")
            ok = False
        elif run(["gh", "auth", "status"], check=False).returncode != 0:
            warn("gh belum login")
            missing.append("GitHub CLI login")
            ok = False
    
    if need_keytool and not find_keytool():
        missing.append("keytool (JDK)")
        ok = False
    
    if missing:
        print("\n[!] Prasyarat yang belum lengkap:")
        for m in missing:
            print(f"    - {m}")
        print("\n    Cara install:")
        print("    - git: https://git-scm.com/downloads")
        print("    - gh: https://cli.github.com")
        print("    - keytool: Install JDK atau Android Studio")
        print("    - Login gh: jalankan 'gh auth login'")
    
    return ok

def read_project(path=None):
    root = Path(path).resolve() if path else Path(__file__).resolve().parent
    pubspec = root / "pubspec.yaml"
    
    if not pubspec.exists():
        die(f"pubspec.yaml tidak ditemukan di {root}.\n"
            f"    Taruh {SCRIPT_NAME} di root proyek Flutter (sejajar pubspec.yaml).")
    
    if not (root / "android").is_dir():
        die("Folder android/ tidak ada.\n"
            "    Jalankan: flutter create --platforms=android .")
    
    m = re.search(r"^name:\s*([A-Za-z0-9_]+)", pubspec.read_text(encoding="utf-8"), re.M)
    return root, (m.group(1) if m else root.name)

# ---- Keystore management ---------------------------------------------------
def ensure_keystore(name, keystore_path=None, alias=None, password=None, dname=None):
    store = HOME_DIR / name
    jks = store / "upload-keystore.jks"
    cred_file = store / "credentials.json"
    
    if jks.exists() and cred_file.exists():
        log(f"Keystore lama dipakai ulang: {jks}")
        return jks, json.loads(cred_file.read_text(encoding="utf-8"))
    
    store.mkdir(parents=True, exist_ok=True)
    
    if keystore_path:
        src = Path(keystore_path).expanduser()
        if not src.exists():
            die(f"Keystore tidak ditemukan: {src}")
        alias = alias or DEFAULT_ALIAS
        password = password or getpass.getpass("Password keystore: ")
        shutil.copy2(src, jks)
        log("Keystore yang ada disalin ke penyimpanan lokal")
    else:
        keytool = find_keytool()
        if not keytool:
            die("keytool tidak ditemukan. Install JDK atau set JAVA_HOME.")
        
        alias = DEFAULT_ALIAS
        password = secrets.token_urlsafe(18)
        dname = dname or f"CN={name}, O={DEFAULT_ORG}, C={DEFAULT_COUNTRY}"
        
        run([
            keytool, "-genkeypair", "-v",
            "-keystore", str(jks), "-storetype", "PKCS12",
            "-storepass", password, "-keypass", password,
            "-alias", alias, "-keyalg", "RSA", "-keysize", "2048",
            "-validity", "10000", "-dname", dname,
        ])
        log(f"Keystore baru dibuat: {jks}")
    
    creds = {"alias": alias, "password": password, "keystore": str(jks)}
    cred_file.write_text(json.dumps(creds, indent=2), encoding="utf-8")
    
    try:
        os.chmod(cred_file, 0o600)
        os.chmod(jks, 0o600)
    except OSError:
        pass
    
    return jks, creds

# ---- Workflow & Gradle setup -----------------------------------------------
def write_workflow(root, flutter_version=None):
    wf = root / ".github" / "workflows" / WORKFLOW_FILE
    wf.parent.mkdir(parents=True, exist_ok=True)
    
    text = WORKFLOW_TEMPLATE
    text = text.replace(
        "          __FLUTTER_VERSION__\n",
        f"          flutter-version: '{flutter_version}'\n" if flutter_version else "",
    )
    wf.write_text(text, encoding="utf-8")
    log(f"Workflow ditulis: {wf.relative_to(root)}")

def patch_gradle(root):
    app = root / "android" / "app"
    
    if (app / "build.gradle.kts").exists():
        path, kts = app / "build.gradle.kts", True
    elif (app / "build.gradle").exists():
        path, kts = app / "build.gradle", False
    else:
        warn("build.gradle(.kts) tidak ditemukan di android/app")
        return None
    
    text = path.read_text(encoding="utf-8")
    
    if "key.properties" in text:
        log(f"{path.name} sudah memuat signing, dilewati")
        return path
    
    m = re.search(r"^android\s*\{", text, re.M)
    if not m:
        warn(f"Blok 'android {{' tidak ditemukan di {path.name}; patch manual diperlukan")
        return None
    
    loader, signing = (KTS_LOADER, KTS_SIGNING) if kts else (GROOVY_LOADER, GROOVY_SIGNING)
    
    if kts:
        pattern = r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)'
        replacement = ('signingConfig = if (keystorePropertiesFile.exists()) '
                      'signingConfigs.getByName("release") else signingConfigs.getByName("debug")')
    else:
        pattern = r"signingConfig\s+signingConfigs\.debug"
        replacement = ("signingConfig keystorePropertiesFile.exists() ? "
                      "signingConfigs.release : signingConfigs.debug")
    
    eol = text.index("\n", m.end())
    text = text[:eol + 1] + signing + text[eol + 1:]
    text = text[:m.start()] + loader + text[m.start():]
    
    if kts and "import java.util.Properties" not in text:
        text = "import java.io.FileInputStream\nimport java.util.Properties\n" + text
    
    text, count = re.subn(pattern, lambda _: replacement, text)
    path.write_text(text, encoding="utf-8")
    
    if count == 0:
        warn(f"Baris signingConfig di buildTypes.release tidak ketemu di {path.name}.")
    else:
        log(f"{path.name} dipatch untuk signing release")
    
    return path

def update_gitignore(root):
    gi = root / ".gitignore"
    existing = gi.read_text(encoding="utf-8") if gi.exists() else FLUTTER_GITIGNORE
    wanted = IGNORE_LINES + [SCRIPT_NAME]
    have = {line.strip() for line in existing.splitlines()}
    missing = [x for x in wanted if x not in have]
    
    if not missing and gi.exists():
        return
    
    prefix = "" if existing.endswith("\n") else "\n"
    gi.write_text(existing + (prefix + "\n# flutter_ci\n" + "\n".join(missing) + "\n" if missing else ""),
                  encoding="utf-8")
    log(f".gitignore diperbarui (+{len(missing)} baris)")

# ---- Git helpers -----------------------------------------------------------
def has_commits(root):
    return git(root, "rev-parse", "--verify", "HEAD", check=False).returncode == 0

def head_sha(root):
    return git(root, "rev-parse", "HEAD").stdout.strip()

def current_branch(root):
    b = git(root, "branch", "--show-current").stdout.strip()
    if not b:
        die("HEAD sedang detached. Pindah ke sebuah branch dulu (mis. git checkout main).")
    return b

def is_dirty(root):
    return bool(git(root, "status", "--porcelain").stdout.strip())

def unpushed_count(root):
    r = git(root, "rev-list", "--count", "@{u}..HEAD", check=False)
    return int(r.stdout.strip()) if r.returncode == 0 and r.stdout.strip().isdigit() else None

def is_sensitive(path):
    p = Path(path)
    return (p.suffix.lower() in SENSITIVE_SUFFIXES or p.name in SENSITIVE_NAMES
            or p.name.startswith("service-account"))

def stage_all(root):
    git(root, "add", "-A")
    staged = git(root, "diff", "--cached", "--name-only").stdout.splitlines()
    bad = [f for f in staged if is_sensitive(f)]
    
    if bad:
        committed_before = has_commits(root)
        for f in bad:
            tracked = committed_before and git(root, "cat-file", "-e", f"HEAD:{f}", check=False).returncode == 0
            if tracked:
                warn(f"{f} SUDAH ter-track git sebelumnya. Hapus dengan: git rm --cached \"{f}\"")
            else:
                git(root, "rm", "--cached", "-q", "--ignore-unmatch", "--", f)
                warn(f"File rahasia tidak ikut di-commit: {f}")
    
    return [f for f in staged if f not in bad]

def do_commit(root, msg):
    r = run(["git", "commit", "-m", msg], cwd=root, check=False)
    if r.returncode == 0:
        return True
    
    out = (r.stdout or "") + (r.stderr or "")
    low = out.lower()
    
    if "nothing to commit" in low or "no changes added" in low:
        return False
    
    hint = ("\n    Isi dulu identitas git:\n"
            "    git config --global user.name \"Nama\"\n"
            "    git config --global user.email \"email@contoh.com\"") if "who you are" in low else ""
    
    die(f"git commit gagal:\n{out.strip()}{hint}")

def push_branch(root, branch):
    r = git(root, "push", "-u", "origin", branch, check=False)
    
    if r.returncode == 0:
        log(f"Push ke origin/{branch}")
        return
    
    err = (r.stderr or "") + (r.stdout or "")
    low = err.lower()
    
    if "rejected" in low or "non-fast-forward" in low or "fetch first" in low:
        warn("Remote punya commit baru; mencoba pull --rebase...")
        p = git(root, "pull", "--rebase", "origin", branch, check=False)
        if p.returncode != 0:
            git(root, "rebase", "--abort", check=False)
            die("Pull --rebase bentrok. Selesaikan manual:\n"
                f"      git pull --rebase origin {branch}\n"
                "      lalu jalankan skrip ini lagi.")
        git(root, "push", "-u", "origin", branch)
        log(f"Push ke origin/{branch} (setelah rebase)")
        return
    
    hint = "\n    Coba: gh auth setup-git   lalu ulangi." if (
        "authentication" in low or "could not read" in low or "403" in low) else ""
    
    die(f"git push gagal:\n{err.strip()}{hint}")

# ---- GitHub operations -----------------------------------------------------
def ensure_repo(root, name, repo_name=None, public=False):
    if not (root / ".git").exists():
        git(root, "init", "-b", "main")
        log("git init")
    
    if git(root, "remote", "get-url", "origin", check=False).returncode != 0:
        visibility = "--public" if public else "--private"
        r = run(["gh", "repo", "create", repo_name or name, visibility,
                "--source", str(root), "--remote", "origin"], cwd=root, check=False)
        
        if r.returncode != 0:
            die("Gagal membuat repo GitHub:\n" + (r.stderr or r.stdout).strip() +
                "\n\n    Kalau repo sudah ada, hubungkan manual:\n"
                "      git remote add origin https://github.com/<user>/<repo>.git")
        
        log(f"Repo GitHub dibuat ({'public' if public else 'private'})")
    
    r = run(["gh", "repo", "view", "--json", "nameWithOwner", "-q", ".nameWithOwner"], cwd=root)
    return r.stdout.strip()

def set_secrets(repo, jks, creds):
    values = {
        "KEYSTORE_BASE64": base64.b64encode(Path(jks).read_bytes()).decode(),
        "KEYSTORE_PASSWORD": creds["password"],
        "KEY_PASSWORD": creds["password"],
        "KEY_ALIAS": creds["alias"],
    }
    
    for key, value in values.items():
        run(["gh", "secret", "set", key, "--repo", repo], input=value)
    
    log(f"4 secrets terpasang di {repo}")

def initial_commit_and_push(root, gradle_path):
    branch = current_branch(root)
    
    if has_commits(root):
        paths = [f".github/workflows/{WORKFLOW_FILE}", ".gitignore"]
        if gradle_path:
            paths.append(str(gradle_path.relative_to(root)).replace("\\", "/"))
        
        git(root, "add", "--", *paths)
        
        if git(root, "diff", "--cached", "--quiet", "--", *paths, check=False).returncode == 0:
            log("File CI sudah ter-commit, tidak ada perubahan baru")
        else:
            do_commit(root, "ci: build APK via GitHub Actions")
            log("Commit file CI")
    else:
        files = stage_all(root)
        do_commit(root, "Initial commit + CI build APK")
        log(f"Commit pertama ({len(files)} file)")
    
    push_branch(root, branch)

# ---- Build monitoring ------------------------------------------------------
def list_runs(root):
    r = run(["gh", "run", "list", "--workflow", WORKFLOW_FILE, "--limit", "20",
            "--json", "databaseId,headSha,event"], cwd=root, check=False)
    try:
        return json.loads(r.stdout or "[]")
    except ValueError:
        return []

def find_run(root, sha, exclude=()):
    for item in list_runs(root):
        if item.get("headSha") == sha and item["databaseId"] not in exclude:
            return item["databaseId"]
    return None

def poll_run(root, sha, exclude, tries):
    for _ in range(tries):
        time.sleep(3)
        found = find_run(root, sha, exclude)
        if found:
            return found
    return None

def wait_for_build(root, sha, out_dir, fresh=False):
    before = {item["databaseId"] for item in list_runs(root)}
    run_id = None
    
    if not fresh:
        run_id = find_run(root, sha)
    
    if not run_id:
        step("Menunggu GitHub memulai build...")
        run_id = poll_run(root, sha, before, 10)
    
    if not run_id:
        step("Memicu build manual...")
        run(["gh", "workflow", "run", WORKFLOW_FILE, "--ref", current_branch(root)], cwd=root)
        run_id = poll_run(root, sha, before, 20)
    
    if not run_id:
        die("Run build tidak muncul. Cek tab Actions di GitHub.")
    
    step(f"Menunggu build #{run_id} selesai...")
    print("    (Tekan Ctrl+C untuk berhenti menunggu; build tetap jalan di GitHub)")
    
    watch = subprocess.run(["gh", "run", "watch", str(run_id), "--exit-status"], cwd=root)
    
    if watch.returncode != 0:
        die(f"Build gagal. Lihat penyebabnya:\n"
            f"    gh run view {run_id} --log-failed")
    
    target = Path(out_dir) / f"run-{run_id}"
    if target.exists():
        shutil.rmtree(target)
    target.mkdir(parents=True, exist_ok=True)
    
    step(f"Mengunduh hasil build ke {target}")
    run(["gh", "run", "download", str(run_id), "-D", str(target)], cwd=root)
    
    print("\n[✓] Build selesai!")
    for f in sorted(target.rglob("*")):
        if f.suffix in (".apk", ".aab"):
            print(f"    {f}  ({f.stat().st_size / 1_048_576:.1f} MB)")
    
    return target

# ---- Main commands ---------------------------------------------------------
def is_initialized(root):
    return ((root / ".github" / "workflows" / WORKFLOW_FILE).exists()
            and (root / ".git").exists()
            and git(root, "remote", "get-url", "origin", check=False).returncode == 0)

def cmd_setup(root, name):
    """Setup project baru: buat repo + CI + build pertama"""
    step("1. Cek prasyarat")
    if not check_tools():
        die("Prasyarat belum lengkap.")
    
    step("2. Buat keystore untuk signing APK")
    jks, creds = ensure_keystore(name)
    
    step("3. Setup GitHub Actions workflow")
    write_workflow(root)
    
    step("4. Konfigurasi signing di Gradle")
    gradle_path = patch_gradle(root)
    
    step("5. Update .gitignore")
    update_gitignore(root)
    
    step("6. Buat repo GitHub dan upload secrets")
    repo_name = ask_text("Nama repo GitHub", name)
    public = ask_yes("Repo public?", False)
    repo = ensure_repo(root, name, repo_name, public)
    
    if repo:
        set_secrets(repo, jks, creds)
    
    step("7. Commit dan push ke GitHub")
    initial_commit_and_push(root, gradle_path)
    
    step("8. Tunggu build APK selesai")
    if ask_yes("Tunggu build selesai dan unduh APK?", True):
        out_dir = root / "dist"
        wait_for_build(root, head_sha(root), out_dir)
    
    print("\n" + "="*60)
    print("[✓] Setup selesai!")
    print("="*60)
    print(f"    Keystore & password : {jks.parent}")
    print("    ⚠️  BACKUP folder ini! Kalau hilang, update tidak bisa ditandatangani.")
    if repo:
        print(f"    Repo GitHub         : https://github.com/{repo}")
    print("="*60)

def cmd_update(root):
    """Update project: commit perubahan + push + build"""
    step("1. Cek prasyarat")
    if not check_tools(need_keytool=False):
        die("Prasyarat belum lengkap.")
    
    if not is_initialized(root):
        die(f"Proyek belum di-setup. Jalankan mode 'Setup Project Baru' dulu.")
    
    step("2. Cek status project")
    branch = current_branch(root)
    dirty = is_dirty(root)
    unpushed = unpushed_count(root)
    
    if not dirty and unpushed == 0:
        log("Tidak ada perubahan baru dan semua commit sudah di-push.")
        if not ask_yes("Tetap build APK dari commit terakhir?", True):
            return
    else:
        if dirty:
            default_msg = "update " + time.strftime("%Y-%m-%d %H:%M")
            msg = ask_text("Pesan commit", default_msg)
            files = stage_all(root)
            
            if files:
                do_commit(root, msg)
                log(f"Commit: {msg} ({len(files)} file)")
            else:
                log("Tidak ada file yang bisa di-commit.")
        
        if unpushed is None or unpushed > 0 or dirty:
            step("3. Push ke GitHub")
            push_branch(root, branch)
    
    step("4. Tunggu build APK selesai")
    if ask_yes("Tunggu build selesai dan unduh APK?", True):
        out_dir = root / "dist"
        wait_for_build(root, head_sha(root), out_dir)
    
    print("\n[✓] Update selesai!")

def cmd_build_only(root):
    """Build APK saja dari commit terakhir"""
    step("1. Cek prasyarat")
    if not check_tools(need_keytool=False):
        die("Prasyarat belum lengkap.")
    
    if not has_commits(root):
        die(f"Belum ada commit. Jalankan mode 'Setup Project Baru' atau 'Update Project' dulu.")
    
    if is_dirty(root):
        warn("Ada perubahan yang belum di-commit.")
        if ask_yes("Commit dan push dulu?", True):
            return cmd_update(root)
        log("Build memakai commit terakhir.")
    
    count = unpushed_count(root)
    if count is None or count > 0:
        warn("Commit terakhir belum di-push.")
        if ask_yes("Push dulu?", True):
            branch = current_branch(root)
            push_branch(root, branch)
    
    step("2. Tunggu build APK selesai")
    out_dir = root / "dist"
    wait_for_build(root, head_sha(root), out_dir)
    
    print("\n[✓] Build selesai!")

def main():
    print("\n" + "="*60)
    print("  Flutter CI Tool - Upload & Build APK Otomatis")
    print("="*60)
    
    try:
        root, name = read_project()
    except SystemExit:
        sys.exit(1)
    
    print(f"\nProject: {name}")
    print(f"Lokasi : {root}")
    
    initialized = is_initialized(root)
    
    if initialized:
        print("\nStatus: ✓ Project sudah di-setup untuk CI/CD")
        choices = [
            "Update Project - Commit perubahan + push + build APK",
            "Build APK Saja - Build dari commit terakhir",
            "Setup Ulang - Hapus setup lama dan mulai dari awal"
        ]
        default = 0
    else:
        print("\nStatus: ✗ Project belum di-setup")
        choices = [
            "Setup Project Baru - Buat repo GitHub + CI + build APK pertama",
            "Build APK Saja - Skip setup, hanya build (butuh repo existing)"
        ]
        default = 0
    
    mode = ask_choice("Apa yang ingin Anda lakukan?", choices, default)
    
    print("\n" + "="*60)
    
    try:
        if not initialized:
            if mode == 0:
                cmd_setup(root, name)
            else:
                cmd_build_only(root)
        else:
            if mode == 0:
                cmd_update(root)
            elif mode == 1:
                cmd_build_only(root)
            else:
                if ask_yes("Yakin ingin setup ulang? Setup lama akan ditimpa.", False):
                    cmd_setup(root, name)
    except KeyboardInterrupt:
        print("\n\nDibatalkan.")
        sys.exit(130)

if __name__ == "__main__":
    main()