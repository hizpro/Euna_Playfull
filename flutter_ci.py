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
# Dibuat oleh flutter_ci.py (Final Optimized)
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

      __AAB_STEPS__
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

# ---------------------------------------------------------------- utilitas --
def log(msg):
    print(f"    {msg}")

def step(msg):
    print(f"[*] {msg}")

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

def ask_yes(question, default=True, assume=None):
    if assume is not None:
        return assume
    if not sys.stdin.isatty():
        return default
    suffix = "[Y/n]" if default else "[y/N]"
    ans = input(f"{question} {suffix} ").strip().lower()
    return default if not ans else ans.startswith("y")

def ask_text(question, default, assume=False):
    if assume or not sys.stdin.isatty():
        return default
    return input(f"{question} [{default}] ").strip() or default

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
    if not shutil.which("git"):
        warn("git tidak ditemukan")
        ok = False
    if need_gh:
        if not shutil.which("gh"):
            warn("GitHub CLI (gh) tidak ditemukan -> https://cli.github.com")
            ok = False
        elif run(["gh", "auth", "status"], check=False).returncode != 0:
            warn("gh belum login -> jalankan: gh auth login")
            ok = False
    if need_keytool and not find_keytool():
        warn("keytool tidak ditemukan. Pasang JDK, atau set JAVA_HOME "
             "(Android Studio: <folder instalasi>/jbr).")
        ok = False
    return ok

def read_project(path):
    root = Path(path).resolve() if path else Path(__file__).resolve().parent
    pubspec = root / "pubspec.yaml"
    if not pubspec.exists():
        die(f"pubspec.yaml tidak ditemukan di {root}.\n"
            f"    Taruh {SCRIPT_NAME} di root proyek Flutter (sejajar pubspec.yaml).")
    if not (root / "android").is_dir():
        die("Folder android/ tidak ada. Jalankan: flutter create --platforms=android .")
    m = re.search(r"^name:\s*([A-Za-z0-9_]+)", pubspec.read_text(encoding="utf-8"), re.M)
    return root, (m.group(1) if m else root.name)

# ---------------------------------------------------------------- keystore --
def ensure_keystore(name, args):
    store = HOME_DIR / name
    jks = store / "upload-keystore.jks"
    cred_file = store / "credentials.json"
    if jks.exists() and cred_file.exists():
        log(f"Keystore lama dipakai ulang: {jks}")
        return jks, json.loads(cred_file.read_text(encoding="utf-8"))
    store.mkdir(parents=True, exist_ok=True)
    if args.keystore:
        src = Path(args.keystore).expanduser()
        if not src.exists():
            die(f"Keystore tidak ditemukan: {src}")
        alias = args.alias or DEFAULT_ALIAS
        password = args.password or getpass.getpass("Password keystore: ")
        shutil.copy2(src, jks)
        log("Keystore yang ada disalin ke penyimpanan lokal")
    else:
        keytool = find_keytool()
        if not keytool:
            die("keytool tidak ditemukan (lihat: python flutter_ci.py doctor)")
        alias = DEFAULT_ALIAS
        password = secrets.token_urlsafe(18)
        dname = args.dname or f"CN={name}, O={DEFAULT_ORG}, C={DEFAULT_COUNTRY}"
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

# ---------------------------------------------------------------- workflow --
def write_workflow(root, flutter_version, aab):
    wf = root / ".github" / "workflows" / WORKFLOW_FILE
    wf.parent.mkdir(parents=True, exist_ok=True)
    text = WORKFLOW_TEMPLATE
    text = text.replace(
        "          __FLUTTER_VERSION__\n",
        f"          flutter-version: '{flutter_version}'\n" if flutter_version else "",
    )
    text = text.replace("      __AAB_STEPS__\n", ("      " + AAB_STEPS) if aab else "")
    wf.write_text(text, encoding="utf-8")
    log(f"Workflow ditulis: {wf.relative_to(root)}")

# ------------------------------------------------------------------ gradle --
def patch_gradle(root):
    """Return path file gradle yang sudah ber-signing, atau None kalau gagal."""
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
        warn(f"Baris signingConfig di buildTypes.release tidak ketemu di {path.name}. "
             f"Tambahkan manual:\n{replacement}")
    else:
        log(f"{path.name} dipatch (signing release, fallback ke debug untuk build lokal)")
    return path

def update_gitignore(root, track_script=False):
    gi = root / ".gitignore"
    existing = gi.read_text(encoding="utf-8") if gi.exists() else FLUTTER_GITIGNORE
    wanted = IGNORE_LINES + ([] if track_script else [SCRIPT_NAME])
    have = {line.strip() for line in existing.splitlines()}
    missing = [x for x in wanted if x not in have]
    if not missing and gi.exists():
        return
    prefix = "" if existing.endswith("\n") else "\n"
    gi.write_text(existing + (prefix + "\n# flutter_ci\n" + "\n".join(missing) + "\n" if missing else ""),
                  encoding="utf-8")
    log(f".gitignore diperbarui (+{len(missing)} baris)")

# ------------------------------------------------------------ git helpers ---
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
    """Jumlah commit lokal yang belum di-push; None kalau belum ada upstream."""
    r = git(root, "rev-list", "--count", "@{u}..HEAD", check=False)
    return int(r.stdout.strip()) if r.returncode == 0 and r.stdout.strip().isdigit() else None

def is_sensitive(path):
    p = Path(path)
    return (p.suffix.lower() in SENSITIVE_SUFFIXES or p.name in SENSITIVE_NAMES
            or p.name.startswith("service-account"))

def stage_all(root):
    """git add -A, tapi file rahasia dikeluarkan dari staging."""
    git(root, "add", "-A")
    staged = git(root, "diff", "--cached", "--name-only").stdout.splitlines()
    bad = [f for f in staged if is_sensitive(f)]
    if bad:
        committed_before = has_commits(root)
        for f in bad:
            tracked = committed_before and git(root, "cat-file", "-e", f"HEAD:{f}", check=False).returncode == 0
            if tracked:
                warn(f"{f} SUDAH ter-track git sebelumnya. Hapus dari git dengan: git rm --cached \"{f}\"")
            else:
                git(root, "rm", "--cached", "-q", "--ignore-unmatch", "--", f)
                warn(f"File rahasia tidak ikut di-commit: {f}")
    return [f for f in staged if f not in bad]

def do_commit(root, msg, only=None):
    cmd = ["git", "commit", "-m", msg] + (["-o", "--", *only] if only else [])
    r = run(cmd, cwd=root, check=False)
    if r.returncode == 0:
        return True
    out = (r.stdout or "") + (r.stderr or "")
    low = out.lower()
    if "nothing to commit" in low or "no changes added" in low:
        return False
    hint = ("\n    Isi dulu identitas git:\n"
            "    git config --global user.name \"Nama\"\n"
            "      git config --global user.email \"email@contoh.com\"") if "who you are" in low else ""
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
            die("Pull --rebase bentrok (ada konflik). Selesaikan manual:\n"
                f"      git pull --rebase origin {branch}\n"
                "      lalu jalankan skrip ini lagi.")
        git(root, "push", "-u", "origin", branch)
        log(f"Push ke origin/{branch} (setelah rebase)")
        return
    hint = "\n    Coba: gh auth setup-git   lalu ulangi." if (
        "authentication" in low or "could not read" in low or "403" in low) else ""
    die(f"git push gagal:\n{err.strip()}{hint}")

# ------------------------------------------------------------ github -------
def ensure_repo(root, name, args):
    if not (root / ".git").exists():
        git(root, "init", "-b", "main")
        log("git init")
    if git(root, "remote", "get-url", "origin", check=False).returncode != 0:
        if args.no_repo:
            return None
        visibility = "--public" if args.public else "--private"
        r = run(["gh", "repo", "create", args.repo or name, visibility,
                "--source", str(root), "--remote", "origin"], cwd=root, check=False)
        if r.returncode != 0:
            die("Gagal membuat repo GitHub:\n" + (r.stderr or r.stdout).strip() +
                "\n\n    Kalau repo-nya sudah ada di GitHub, hubungkan manual lalu jalankan ulang:\n"
                "      git remote add origin https://github.com/<user>/<repo>.git")
        log(f"Repo GitHub dibuat ({'public' if args.public else 'private'})")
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
            do_commit(root, "ci: build APK via GitHub Actions", only=paths)
            log("Commit file CI")
    else:
        files = stage_all(root)
        do_commit(root, "Initial commit + CI build APK")
        log(f"Commit pertama ({len(files)} file)")
    push_branch(root, branch)

# ------------------------------------------------------------ runs / build --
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

def wait_for_build(root, sha, out, fresh=False, wait_for_push=False):
    before = {item["databaseId"] for item in list_runs(root)}
    run_id = None
    if not fresh:
        run_id = find_run(root, sha)
    if not run_id and wait_for_push:
        step("Menunggu GitHub memulai build dari push...")
        run_id = poll_run(root, sha, before, 10)
    if not run_id:
        step("Memicu build manual (workflow_dispatch)")
        run(["gh", "workflow", "run", WORKFLOW_FILE, "--ref", current_branch(root)], cwd=root)
        run_id = poll_run(root, sha, before, 20)
    if not run_id:
        die("Run build tidak muncul. Cek tab Actions di GitHub.")
    step(f"Menunggu build #{run_id} (Ctrl+C untuk berhenti menunggu; build tetap jalan di GitHub)")
    watch = subprocess.run(["gh", "run", "watch", str(run_id), "--exit-status"], cwd=root)
    if watch.returncode != 0:
        die(f"Build gagal. Lihat penyebabnya:\n"
            f"    gh run view {run_id} --log-failed\n"
            "    Kirim output itu ke Claude kalau butuh bantuan.")
    target = Path(out) / f"run-{run_id}"
    if target.exists():
        shutil.rmtree(target)
    target.mkdir(parents=True, exist_ok=True)
    step(f"Unduh hasil build ke {target}")
    run(["gh", "run", "download", str(run_id), "-D", str(target)], cwd=root)
    print("\n[ok] Build selesai.")
    for f in sorted(target.rglob("*")):
        if f.suffix in (".apk", ".aab"):
            print(f"     {f}  ({f.stat().st_size / 1_048_576:.1f} MB)")

# ---------------------------------------------------------------- perintah --
def init_defaults(**kw):
    d = dict(path=None, repo=None, public=False, no_repo=False, push=True,
             flutter_version=None, aab=False, keystore=None, alias=None,
             password=None, dname=None, track_script=False)
    d.update(kw)
    return types.SimpleNamespace(**d)

def is_initialized(root):
    return ((root / ".github" / "workflows" / WORKFLOW_FILE).exists()
            and (root / ".git").exists()
            and git(root, "remote", "get-url", "origin", check=False).returncode == 0)

def cmd_doctor(args):
    step("Cek prasyarat")
    if check_tools():
        print("[ok] Semua siap.")
    else:
        sys.exit(1)

def cmd_init(args):
    step("Cek prasyarat")
    if not check_tools(need_keytool=not args.keystore, need_gh=not args.no_repo):
        die("Prasyarat belum lengkap.")
    root, name = read_project(args.path)
    step(f"Proyek: {name}  ({root})")
    step("Keystore")
    jks, creds = ensure_keystore(name, args)
    step("Workflow GitHub Actions")
    write_workflow(root, args.flutter_version, args.aab)
    step("Konfigurasi signing Gradle")
    gradle_path = patch_gradle(root)
    step(".gitignore")
    update_gitignore(root, args.track_script)
    repo = None
    if not args.no_repo:
        step("Repo & secrets GitHub")
        repo = ensure_repo(root, name, args)
        if repo:
            set_secrets(repo, jks, creds)
        else:
            warn("--no-repo: secrets harus dipasang manual "
                 "(KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, KEY_ALIAS)")
    if args.push and repo:
        step("Upload pertama ke GitHub")
        initial_commit_and_push(root, gradle_path)
    print("\n[ok] Setup selesai.")
    print(f"     Keystore & password : {jks.parent}   <- BACKUP folder ini!")
    if repo:
        print(f"     Repo                : https://github.com/{repo}")
    if not args.push:
        print("     Berikutnya          : python flutter_ci.py up")

def do_up(root, message, assume_yes):
    """Commit semua perubahan + push. Return True kalau ada yang di-push."""
    branch = current_branch(root)
    dirty = is_dirty(root)
    unpushed = unpushed_count(root)
    if not dirty and unpushed == 0:
        log("Tidak ada perubahan baru dan semua commit sudah di-push.")
        return False
    if dirty:
        default_msg = "update " + time.strftime("%Y-%m-%d %H:%M")
        msg = message or ask_text("Pesan commit?", default_msg, assume=assume_yes)
        files = stage_all(root)
        if files:
            do_commit(root, msg)
            log(f"Commit: {msg}  ({len(files)} file)")
        else:
            log("Tidak ada file yang bisa di-commit.")
    if unpushed == 0:
        return False
    push_branch(root, branch)
    return True

def cmd_up(args):
    if not check_tools(need_keytool=False):
        die("Prasyarat belum lengkap.")
    root, _ = read_project(args.path)
    if not is_initialized(root):
        die(f"Proyek belum di-setup. Jalankan dulu: python {SCRIPT_NAME}")
    step("Commit & push")
    pushed = do_up(root, args.message, args.yes)
    if args.build:
        out = Path(args.out) if args.out else root / "dist"
        wait_for_build(root, head_sha(root), out, wait_for_push=pushed)

def cmd_build(args):
    if not check_tools(need_keytool=False):
        die("Prasyarat belum lengkap.")
    root, _ = read_project(args.path)
    if not has_commits(root):
        die(f"Belum ada commit. Jalankan dulu: python {SCRIPT_NAME}")
    if is_dirty(root):
        warn("Ada perubahan yang belum di-commit; build memakai commit terakhir. "
             f"Pakai 'python {SCRIPT_NAME} up --build' agar ikut disertakan.")
    count = unpushed_count(root)
    if count is None or count > 0:
        die(f"Commit terakhir belum di-push. Jalankan: python {SCRIPT_NAME} up --build")
    out = Path(args.out) if args.out else root / "dist"
    wait_for_build(root, head_sha(root), out, fresh=args.fresh)

def cmd_release(args):
    if not check_tools(need_keytool=False):
        die("Prasyarat belum lengkap.")
    root, _ = read_project(args.path)
    if not re.match(r"^v\d", args.tag):
        die("Tag harus diawali 'v' diikuti angka, mis. v1.0.0 (sesuai trigger workflow).")
    git(root, "tag", args.tag)
    git(root, "push", "origin", args.tag)
    print(f"[ok] Tag {args.tag} dipush. APK akan muncul di GitHub Releases setelah build selesai.")

def cmd_auto(args):
    """Mode default: tentukan sendiri setup pertama atau update, lalu tawarkan build."""
    root, name = read_project(args.path)
    if not check_tools(need_keytool=not is_initialized(root)):
        die("Prasyarat belum lengkap. Cek juga: python flutter_ci.py doctor")
    out = root / "dist"
    assume = True if args.yes else None
    if not is_initialized(root):
        print(f"Proyek '{name}' belum di-setup untuk build otomatis.")
        if not ask_yes("Setup CI + buat repo GitHub (private) + upload pertama sekarang?", True, assume):
            print("Dibatalkan.")
            return
        cmd_init(init_defaults(path=str(root)))
        pushed = True
    else:
        step("Commit & push")
        pushed = do_up(root, args.message, args.yes)
    if args.no_build or not has_commits(root):
        return
    if ask_yes("Tunggu build selesai dan unduh APK?", True, assume):
        wait_for_build(root, head_sha(root), out, wait_for_push=pushed)

def main():
    p = argparse.ArgumentParser(description="Upload ke GitHub + build APK Flutter via GitHub Actions")
    p.add_argument("-y", "--yes", action="store_true", help="jawab ya untuk semua pertanyaan")
    p.add_argument("-m", "--message", help="pesan commit")
    p.add_argument("--no-build", action="store_true", help="jangan tunggu/unduh build")
    p.set_defaults(func=cmd_auto, path=None)
    sub = p.add_subparsers(dest="cmd")
    sub.add_parser("doctor", help="cek prasyarat").set_defaults(func=cmd_doctor)
    i = sub.add_parser("init", help="setup CI dengan opsi manual")
    i.add_argument("path", nargs="?")
    i.add_argument("--repo", help="nama repo GitHub (default: nama di pubspec)")
    i.add_argument("--public", action="store_true", help="repo public (default private)")
    i.add_argument("--no-repo", action="store_true", help="jangan buat repo GitHub")
    i.add_argument("--push", action="store_true", help="commit + push setelah setup")
    i.add_argument("--flutter-version", help="kunci versi Flutter, mis. 3.35.0")
    i.add_argument("--aab", action="store_true", help="ikut build App Bundle (.aab)")
    i.add_argument("--keystore", help="pakai keystore yang sudah ada")
    i.add_argument("--alias", help="alias key untuk --keystore")
    i.add_argument("--password", help="password keystore (sama dengan password key)")
    i.add_argument("--dname", help='mis. "CN=Nama, O=Org, C=ID"')
    i.add_argument("--track-script", action="store_true",
                   help=f"ikutkan {SCRIPT_NAME} ke git (default: di-ignore)")
    i.set_defaults(func=cmd_init)
    u = sub.add_parser("up", help="commit semua perubahan + push")
    u.add_argument("path", nargs="?")
    u.add_argument("-m", "--message")
    u.add_argument("-y", "--yes", action="store_true")
    u.add_argument("--build", action="store_true", help="tunggu build & unduh APK")
    u.add_argument("--out")
    u.set_defaults(func=cmd_up)
    b = sub.add_parser("build", help="tunggu/unduh APK dari commit terakhir yang di-push")
    b.add_argument("path", nargs="?")
    b.add_argument("--fresh", action="store_true", help="paksa build baru")
    b.add_argument("--out")
    b.set_defaults(func=cmd_build)
    r = sub.add_parser("release", help="buat tag versi -> GitHub Release")
    r.add_argument("tag")
    r.add_argument("path", nargs="?")
    r.set_defaults(func=cmd_release)
    args = p.parse_args()
    try:
        args.func(args)
    except KeyboardInterrupt:
        print("\nDibatalkan.")
        sys.exit(130)

if __name__ == "__main__":
    main()