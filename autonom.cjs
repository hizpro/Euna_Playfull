#!/usr/bin/env node
/**
 * autonom.cjs (All-in-One) - Setup prasyarat + CI Flutter
 * Cek git, gh, keytool, Flutter -> bantu install/login -> setup CI
 */

const { execSync, spawnSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const readline = require('readline');

// --- KONFIGURASI ---
const API_BASE = 'https://api.hezekiahteam.com/euna/v1';
const MODELS_DIR = 'lib/models';
const SERVICES_DIR = 'lib/services';
const EXAMPLES_DIR = 'lib/examples';
const WORKFLOW_DIR = '.github/workflows';

// --- UTILITAS ---
const log = (msg) => console.log(`\x1b[36m[*]\x1b[0m ${msg}`);
const success = (msg) => console.log(`\x1b[32m[✓]\x1b[0m ${msg}`);
const warn = (msg) => console.log(`\x1b[33m[!]\x1b[0m ${msg}`);
const error = (msg) => console.log(`\x1b[31m[x]\x1b[0m ${msg}`);
const info = (msg) => console.log(`\x1b[90m[i]\x1b[0m ${msg}`);
const header = (msg) => console.log(`\n\x1b[1m${msg}\x1b[0m`);

function fileExists(p) { return fs.existsSync(path.resolve(p)); }
function ensureDir(dir) {
  const full = path.resolve(dir);
  if (!fs.existsSync(full)) fs.mkdirSync(full, { recursive: true });
}

function run(cmd, opts = {}) {
  const r = spawnSync(cmd, { shell: true, stdio: opts.silent ? 'pipe' : 'inherit' });
  return { ok: r.status === 0, stdout: (r.stdout || '').toString(), stderr: (r.stderr || '').toString() };
}

function ask(question, defaultValue = '') {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  const suffix = defaultValue ? ` [${defaultValue}]` : '';
  return new Promise((resolve) => {
    rl.question(`${question}${suffix}: `, (ans) => {
      rl.close();
      resolve(ans.trim() || defaultValue);
    });
  });
}

function askYesNo(question, defaultYes = false) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  const suffix = defaultYes ? '[Y/n]' : '[y/N]';
  return new Promise((resolve) => {
    rl.question(`${question} ${suffix}: `, (ans) => {
      rl.close();
      const a = ans.trim().toLowerCase();
      if (a === '') resolve(defaultYes);
      else resolve(a.startsWith('y'));
    });
  });
}

// --- DETEKSI TOOLS ---
function detectTools() {
  const result = {
    git: false, gitConfigured: false,
    gh: false, ghLoggedIn: false,
    keytool: false, javaHome: false,
    flutter: false,
    pubspec: false,
  };

  // Git
  const git = run('git --version', { silent: true });
  if (git.ok) {
    result.git = true;
    const name = run('git config --global user.name', { silent: true });
    const email = run('git config --global user.email', { silent: true });
    result.gitConfigured = name.ok && name.stdout.trim() && email.ok && email.stdout.trim();
  }

  // GitHub CLI
  const gh = run('gh --version', { silent: true });
  if (gh.ok) {
    result.gh = true;
    const status = run('gh auth status', { silent: true });
    result.ghLoggedIn = status.ok && !status.stderr.toLowerCase().includes('not logged');
  }

  // Keytool / JDK
  const keytool = run('keytool -help', { silent: true });
  if (keytool.ok) {
    result.keytool = true;
  } else {
    const javaHome = process.env.JAVA_HOME;
    if (javaHome) {
      const candidate = path.join(javaHome, 'bin', process.platform === 'win32' ? 'keytool.exe' : 'keytool');
      if (fs.existsSync(candidate)) result.keytool = true;
    }
  }

  // Flutter
  const flutter = run('flutter --version', { silent: true });
  result.flutter = flutter.ok;

  // Pubspec
  result.pubspec = fileExists('pubspec.yaml');

  return result;
}

function printInstallGuide(tool) {
  const guides = {
    git: {
      name: 'Git',
      url: 'https://git-scm.com/downloads',
      cmd: 'Download dari website, install, restart terminal',
    },
    gh: {
      name: 'GitHub CLI (gh)',
      url: 'https://cli.github.com',
      cmd: 'winget install --id GitHub.cli  (Windows)  atau  brew install gh  (Mac)',
    },
    keytool: {
      name: 'JDK / Android Studio',
      url: 'https://developer.android.com/studio',
      cmd: 'Install Android Studio (sudah include JDK + keytool)',
    },
    flutter: {
      name: 'Flutter SDK',
      url: 'https://docs.flutter.dev/get-started/install',
      cmd: 'Download dari website, extract, tambahkan ke PATH',
    },
  };
  const g = guides[tool];
  console.log(`\n  📦 ${g.name}`);
  console.log(`     Download: ${g.url}`);
  console.log(`     Install:  ${g.cmd}`);
}

// --- STEP 1: CEK & PANDUAN INSTALL ---
async function stepCheckPrerequisites() {
  header('🔍 STEP 1: Cek Prasyarat');
  const t = detectTools();

  const missing = [];
  if (!t.git) missing.push('git');
  if (!t.gh) missing.push('gh');
  if (!t.keytool) missing.push('keytool');
  if (!t.flutter) missing.push('flutter');
  if (!t.pubspec) missing.push('pubspec.yaml');

  if (missing.length === 0) {
    success('Semua prasyarat dasar terpenuhi!');
  } else {
    warn(`Ada ${missing.length} yang belum terinstall:`);
    missing.forEach(m => printInstallGuide(m));
    console.log('\n  Setelah install, restart terminal lalu jalankan ulang script ini.');
    
    if (missing.includes('pubspec.yaml')) {
      error('Folder ini bukan project Flutter. Jalankan di folder yang ada pubspec.yaml-nya.');
      process.exit(1);
    }
    
    const cont = await askYesNo('\nLanjutkan setup untuk yang sudah terinstall?', true);
    if (!cont) {
      log('Dibatalkan. Install dulu yang missing, lalu jalankan ulang.');
      process.exit(0);
    }
  }

  // Git config
  if (t.git && !t.gitConfigured) {
    warn('Git terinstall tapi belum dikonfigurasi.');
    const name = await ask('Nama (git config user.name)', 'Hezekiah');
    const email = await ask('Email (git config user.email)', 'dev@hezekiahteam.com');
    run(`git config --global user.name "${name}"`);
    run(`git config --global user.email "${email}"`);
    success(`Git dikonfigurasi: ${name} <${email}>`);
  }

  // GitHub CLI login
  if (t.gh && !t.ghLoggedIn) {
    warn('GitHub CLI terinstall tapi belum login.');
    const doLogin = await askYesNo('Jalankan gh auth login sekarang?', true);
    if (doLogin) {
      log('Login ke GitHub (ikuti instruksi di terminal)...');
      run('gh auth login', { interactive: true });
      const status = run('gh auth status', { silent: true });
      if (status.ok) success('Login GitHub berhasil!');
      else warn('Login mungkin belum selesai. Coba manual: gh auth login');
    }
  }

  return t;
}

// --- STEP 2: CEK API ---
async function stepCheckApi() {
  header('🌐 STEP 2: Cek Koneksi API');
  const https = require('https');
  return new Promise((resolve) => {
    https.get(`${API_BASE}/catalog?since=0`, { timeout: 10000 }, (res) => {
      let data = '';
      res.on('data', (c) => data += c);
      res.on('end', () => {
        if (res.statusCode === 200) {
          success(`API hidup (status ${res.statusCode})`);
          try {
            const json = JSON.parse(data);
            const count = json.playlists?.length || 0;
            info(`  Ditemukan ${count} playlist di API`);
            resolve({ ok: true, data: json });
          } catch { resolve({ ok: true, data: null }); }
        } else {
          warn(`API merespon tapi status ${res.statusCode}`);
          resolve({ ok: false, data: null });
        }
      });
    }).on('error', (err) => {
      error(`Gagal koneksi API: ${err.message}`);
      resolve({ ok: false, data: null });
    });
  });
}

// --- STEP 3: GENERATE MODEL & SERVICE ---
function stepGenerateCode() {
  header('📝 STEP 3: Generate Model & Service Dart');
  ensureDir(MODELS_DIR);
  ensureDir(SERVICES_DIR);
  ensureDir(EXAMPLES_DIR);

  const CATALOG = [
    "import 'package:freezed_annotation/freezed_annotation.dart';",
    "part 'catalog.freezed.dart';",
    "part 'catalog.g.dart';",
    "@freezed",
    "class CatalogResponse with _$CatalogResponse {",
    "  const factory CatalogResponse({",
    "    @JsonKey(name: 'catalog_version') required int catalogVersion,",
    "    required List<Playlist> playlists,",
    "  }) = _CatalogResponse;",
    "  factory CatalogResponse.fromJson(Map<String, dynamic> json) => _$CatalogResponseFromJson(json);",
    "}",
    "@freezed",
    "class Playlist with _$Playlist {",
    "  const factory Playlist({",
    "    required String id, required String name, String? description,",
    "    @JsonKey(name: 'sort_order') required int sortOrder,",
    "    required String accent,",
    "    @JsonKey(name: 'added_in_version') required int addedInVersion,",
    "    @JsonKey(name: 'video_ids') required List<String> videoIds,",
    "    @Default(<Video>[]) List<Video> videos,",
    "  }) = _Playlist;",
    "  factory Playlist.fromJson(Map<String, dynamic> json) => _$PlaylistFromJson(json);",
    "}",
    "@freezed",
    "class Video with _$Video {",
    "  const factory Video({",
    "    required String id, required String title, String? description,",
    "    @JsonKey(name: 'source_type') required String sourceType,",
    "    @JsonKey(name: 'duration_seconds') required int durationSeconds,",
    "    @JsonKey(name: 'thumbnail_url') String? thumbnailUrl,",
    "    @JsonKey(name: 'published_at') String? publishedAt,",
    "    @JsonKey(name: 'added_in_version') required int addedInVersion,",
    "    @JsonKey(name: 'size_bytes') required int sizeBytes,",
    "    required String sha256,",
    "    @JsonKey(name: 'cdn_url') String? cdnUrl,",
    "    @JsonKey(name: 'youtube_id') String? youtubeId,",
    "  }) = _Video;",
    "  factory Video.fromJson(Map<String, dynamic> json) => _$VideoFromJson(json);",
    "}",
    "extension VideoSourceX on Video {",
    "  bool get isYouTube => sourceType == 'youtube';",
    "  bool get isCdn => sourceType == 'cdn';",
    "  String get displayUrl => cdnUrl ?? youtubeId ?? '';",
    "  String get formattedDuration {",
    "    final m = durationSeconds ~/ 60;",
    "    final s = durationSeconds % 60;",
    "    return '${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';",
    "  }",
    "}",
    "extension PlaylistAccentX on Playlist {",
    "  Map<String, String> get accentColors {",
    "    switch (accent.toLowerCase()) {",
    "      case 'sunny': return {'primary': '#FFD93D', 'secondary': '#FF6B6B'};",
    "      case 'lilac': return {'primary': '#C9B1FF', 'secondary': '#9B7EDE'};",
    "      case 'mint':  return {'primary': '#95E1D3', 'secondary': '#6BCB9A'};",
    "      case 'sky':   return {'primary': '#87CEEB', 'secondary': '#5BA4CF'};",
    "      default:      return {'primary': '#B0BEC5', 'secondary': '#78909C'};",
    "    }",
    "  }",
    "}",
    "",
  ].join('\n');

  const SERVICE = [
    "import 'dart:convert';",
    "import 'package:http/http.dart' as http;",
    "import '../models/catalog.dart';",
    "class ApiService {",
    "  static const String _baseUrl = '" + API_BASE + "';",
    "  final http.Client _client;",
    "  int _lastSyncVersion = 0;",
    "  ApiService({http.Client? client}) : _client = client ?? http.Client();",
    "  Future<CatalogResponse> fetchCatalog({int since = 0}) async {",
    "    final uri = Uri.parse('$_baseUrl/catalog?since=$since');",
    "    final response = await _client.get(uri, headers: {'Accept': 'application/json'})",
    "        .timeout(const Duration(seconds: 15));",
    "    if (response.statusCode != 200) {",
    "      throw ApiException('Gagal: ${response.statusCode}', statusCode: response.statusCode);",
    "    }",
    "    final json = jsonDecode(response.body) as Map<String, dynamic>;",
    "    final catalog = CatalogResponse.fromJson(json);",
    "    _lastSyncVersion = catalog.catalogVersion;",
    "    return catalog;",
    "  }",
    "  int get lastSyncVersion => _lastSyncVersion;",
    "  void dispose() { _client.close(); }",
    "}",
    "class ApiException implements Exception {",
    "  final String message; final int? statusCode;",
    "  ApiException(this.message, {this.statusCode});",
    "  @override String toString() => 'ApiException: $message ($statusCode)';",
    "}",
    "",
  ].join('\n');

  const EXAMPLE = [
    "import 'package:flutter/material.dart';",
    "import 'package:flutter_riverpod/flutter_riverpod.dart';",
    "import '../services/api_service.dart';",
    "import '../models/catalog.dart';",
    "final apiServiceProvider = Provider<ApiService>((ref) {",
    "  final api = ApiService();",
    "  ref.onDispose(() => api.dispose());",
    "  return api;",
    "});",
    "final catalogProvider = FutureProvider<CatalogResponse>((ref) async {",
    "  return ref.watch(apiServiceProvider).fetchCatalog();",
    "});",
    "Color _parseColor(String hex) {",
    "  return Color(int.parse('FF' + hex.replaceAll('#', ''), radix: 16));",
    "}",
    "class PlaylistScreen extends ConsumerWidget {",
    "  const PlaylistScreen({super.key});",
    "  @override",
    "  Widget build(BuildContext context, WidgetRef ref) {",
    "    final async = ref.watch(catalogProvider);",
    "    return Scaffold(",
    "      appBar: AppBar(title: const Text('EUNA Playlists')),",
    "      body: async.when(",
    "        loading: () => const Center(child: CircularProgressIndicator()),",
    "        error: (e, _) => Center(child: Text('Error: $e')),",
    "        data: (c) => ListView.builder(",
    "          itemCount: c.playlists.length,",
    "          itemBuilder: (_, i) {",
    "            final p = c.playlists[i];",
    "            final color = _parseColor(p.accentColors['primary'] ?? '#B0BEC5');",
    "            return Card(margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),",
    "              child: ListTile(",
    "                leading: CircleAvatar(backgroundColor: color, child: Text(p.name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),",
    "                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),",
    "                subtitle: Text('${p.videos.length} video • ${p.accent}'),",
    "                trailing: Icon(Icons.play_circle_fill, color: color),",
    "              ),",
    "            );",
    "          },",
    "        ),",
    "      ),",
    "    );",
    "  }",
    "}",
    "",
  ].join('\n');

  fs.writeFileSync(path.join(MODELS_DIR, 'catalog.dart'), CATALOG);
  fs.writeFileSync(path.join(SERVICES_DIR, 'api_service.dart'), SERVICE);
  fs.writeFileSync(path.join(EXAMPLES_DIR, 'playlist_screen.dart'), EXAMPLE);
  success('File Dart di-generate:');
  info('  - lib/models/catalog.dart');
  info('  - lib/services/api_service.dart');
  info('  - lib/examples/playlist_screen.dart');
}

// --- STEP 4: SETUP CI (GITHUB ACTIONS) ---
async function stepSetupCI(tools) {
  header('🚀 STEP 4: Setup GitHub Actions CI');

  if (!tools.gh || !tools.ghLoggedIn) {
    warn('GitHub CLI belum login. Skip setup CI.');
    info('Jalankan manual: gh auth login');
    return;
  }

  const repoName = await ask('Nama repo GitHub', 'euna-safe-world');
  const isPublic = await askYesNo('Repo public?', false);
  const visibility = isPublic ? '--public' : '--private';

  // Init git kalau belum
  if (!fs.existsSync('.git')) {
    run('git init -b main');
    success('git init');
  }

  // Cek remote
  const remote = run('git remote get-url origin', { silent: true });
  if (!remote.ok) {
    log(`Membuat repo GitHub: ${repoName} (${isPublic ? 'public' : 'private'})`);
    const r = run(`gh repo create ${repoName} ${visibility} --source . --remote origin`, { silent: true });
    if (!r.ok) {
      warn(`Gagal buat repo: ${r.stderr}`);
      info('Coba manual: gh repo create ' + repoName);
      return;
    }
    success(`Repo dibuat: https://github.com/HezekiahTeam/${repoName}`);
  }

  // Buat workflow
  ensureDir(WORKFLOW_DIR);
  const workflow = [
    "name: Build APK",
    "on:",
    "  push:",
    "    branches: [main, master]",
    "    tags: ['v*']",
    "  workflow_dispatch:",
    "concurrency:",
    "  group: ${{ github.workflow }}-${{ github.ref }}",
    "  cancel-in-progress: true",
    "permissions:",
    "  contents: write",
    "jobs:",
    "  build:",
    "    runs-on: ubuntu-latest",
    "    timeout-minutes: 30",
    "    steps:",
    "      - name: Checkout",
    "        uses: actions/checkout@v4",
    "        with:",
    "          fetch-depth: 1",
    "      - name: Setup Java",
    "        uses: actions/setup-java@v4",
    "        with:",
    "          distribution: temurin",
    "          java-version: '17'",
    "      - name: Setup Flutter",
    "        uses: subosito/flutter-action@v2",
    "        with:",
    "          channel: stable",
    "          cache: true",
    "      - name: Cache Gradle",
    "        uses: actions/cache@v4",
    "        with:",
    "          path: |",
    "            ~/.gradle/caches",
    "            ~/.gradle/wrapper",
    "          key: ${{ runner.os }}-gradle-${{ hashFiles('**/*.gradle*', '**/gradle-wrapper.properties') }}",
    "          restore-keys: ${{ runner.os }}-gradle-",
    "      - name: Install deps",
    "        run: flutter pub get",
    "      - name: Build APK",
    "        run: flutter build apk --release --no-tree-shake-icons",
    "      - name: Upload APK",
    "        uses: actions/upload-artifact@v4",
    "        with:",
    "          name: app-release-apk",
    "          path: build/app/outputs/flutter-apk/app-release.apk",
    "          retention-days: 30",
    "      - name: GitHub Release (tag)",
    "        if: startsWith(github.ref, 'refs/tags/v')",
    "        uses: softprops/action-gh-release@v2",
    "        with:",
    "          files: build/app/outputs/flutter-apk/app-release.apk",
    "",
  ].join('\n');

  fs.writeFileSync(path.join(WORKFLOW_DIR, 'build-apk.yml'), workflow);
  success('Workflow GitHub Actions dibuat: .github/workflows/build-apk.yml');

  // Commit & push
  run('git add -A');
  run('git commit -m "chore: setup CI + model & service"');
  run('git push -u origin main');
  success('Commit & push ke GitHub');
}

// --- STEP 5: BUILD RUNNER ---
function stepBuildRunner() {
  header('⚙️  STEP 5: Generate Freezed Files');
  log('Menjalankan build_runner...');
  const r = run('dart run build_runner build --delete-conflicting-outputs');
  if (r.ok) success('Freezed files di-generate!');
  else warn('Build runner gagal. Coba manual: dart run build_runner build --delete-conflicting-outputs');
}

// --- MAIN ---
async function main() {
  console.log('\n╔══════════════════════════════════════════════════╗');
  console.log('║   🤖 AUTONOM All-in-One: Flutter Setup Helper   ║');
  console.log('╚══════════════════════════════════════════════════╝\n');

  if (!fileExists('pubspec.yaml')) {
    error('pubspec.yaml tidak ditemukan! Jalankan di root folder Flutter.');
    process.exit(1);
  }

  const tools = await stepCheckPrerequisites();
  await stepCheckApi();
  stepGenerateCode();
  await stepSetupCI(tools);
  stepBuildRunner();

  console.log('\n╔══════════════════════════════════════════════════╗');
  console.log('║   ✅ AUTONOM SELESAI!                            ║');
  console.log('╚══════════════════════════════════════════════════╝\n');
  console.log('📋 Langkah selanjutnya:');
  console.log('   1. flutter run              <- tes di emulator/device');
  console.log('   2. flutter build apk --release  <- build APK lokal');
  console.log('   3. Cek tab Actions di GitHub    <- monitor CI build\n');
}

main().catch(err => {
  error(err.message);
  process.exit(1);
});