#!/usr/bin/env node
/**
 * autonom.cjs - Auto-generate model & service untuk EUNA API
 * Cara pakai: node autonom.cjs (di root folder proyek Flutter)
 */

const fs = require('fs');
const path = require('path');

// --- KONFIGURASI ---
const API_BASE = 'https://api.hezekiahteam.com/euna/v1';
const MODELS_DIR = 'lib/models';
const SERVICES_DIR = 'lib/services';

// --- UTILITAS ---
const log = (msg) => console.log(`\x1b[36m[*]\x1b[0m ${msg}`);
const success = (msg) => console.log(`\x1b[32m[✓]\x1b[0m ${msg}`);
const warn = (msg) => console.log(`\x1b[33m[!]\x1b[0m ${msg}`);
const error = (msg) => console.log(`\x1b[31m[x]\x1b[0m ${msg}`);

function fileExists(p) {
  return fs.existsSync(path.resolve(p));
}

function ensureDir(dir) {
  const fullPath = path.resolve(dir);
  if (!fs.existsSync(fullPath)) {
    fs.mkdirSync(fullPath, { recursive: true });
    log(`Direktori dibuat: ${dir}`);
  }
}

function writeFileSafe(filePath, content, force = false) {
  const fullPath = path.resolve(filePath);
  
  if (fs.existsSync(fullPath) && !force) {
    warn(`File sudah ada: ${filePath}`);
    const ans = require('readline').createInterface({
      input: process.stdin,
      output: process.stdout
    });
    
    return new Promise((resolve) => {
      ans.question('  Timpa? (y/N): ', (answer) => {
        ans.close();
        if (answer.toLowerCase() === 'y') {
          fs.writeFileSync(fullPath, content, 'utf-8');
          success(`File ditimpa: ${filePath}`);
          resolve(true);
        } else {
          log('Dilewati.');
          resolve(false);
        }
      });
    });
  }
  
  fs.writeFileSync(fullPath, content, 'utf-8');
  success(`File dibuat: ${filePath}`);
  return Promise.resolve(true);
}

// --- KONTEN FILE ---

const CATALOG_DART = `import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog.freezed.dart';
part 'catalog.g.dart';

// ============================================================
// ROOT RESPONSE
// ============================================================
@freezed
class CatalogResponse with _$CatalogResponse {
  const factory CatalogResponse({
    @JsonKey(name: 'catalog_version') required int catalogVersion,
    required List<Playlist> playlists,
  }) = _CatalogResponse;

  factory CatalogResponse.fromJson(Map<String, dynamic> json) =>
      _$CatalogResponseFromJson(json);
}

// ============================================================
// PLAYLIST
// ============================================================
@freezed
class Playlist with _$Playlist {
  const factory Playlist({
    required String id,
    required String name,
    String? description,
    @JsonKey(name: 'sort_order') required int sortOrder,
    required String accent,
    @JsonKey(name: 'added_in_version') required int addedInVersion,
    @JsonKey(name: 'video_ids') required List<String> videoIds,
    @Default(<Video>[]) List<Video> videos,
  }) = _Playlist;

  factory Playlist.fromJson(Map<String, dynamic> json) =>
      _$PlaylistFromJson(json);
}

// ============================================================
// VIDEO
// ============================================================
@freezed
class Video with _$Video {
  const factory Video({
    required String id,
    required String title,
    String? description,
    @JsonKey(name: 'source_type') required String sourceType,
    @JsonKey(name: 'duration_seconds') required int durationSeconds,
    @JsonKey(name: 'thumbnail_url') String? thumbnailUrl,
    @JsonKey(name: 'published_at') String? publishedAt,
    @JsonKey(name: 'added_in_version') required int addedInVersion,
    @JsonKey(name: 'size_bytes') required int sizeBytes,
    required String sha256,
    @JsonKey(name: 'cdn_url') String? cdnUrl,
    @JsonKey(name: 'youtube_id') String? youtubeId,
  }) = _Video;

  factory Video.fromJson(Map<String, dynamic> json) =>
      _$VideoFromJson(json);
}

// ============================================================
// HELPER EXTENSIONS
// ============================================================
extension VideoSourceX on Video {
  bool get isYouTube => sourceType == 'youtube';
  bool get isCdn => sourceType == 'cdn';
  String get displayUrl => cdnUrl ?? youtubeId ?? '';
  
  /// Format durasi jadi mm:ss
  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '\${minutes.toString().padLeft(2, '0')}:\${seconds.toString().padLeft(2, '0')}';
  }
}

extension PlaylistAccentX on Playlist {
  /// Mapping accent ke warna tema
  Map<String, String> get accentColors {
    switch (accent.toLowerCase()) {
      case 'sunny':
        return {'primary': '#FFD93D', 'secondary': '#FF6B6B'};
      case 'lilac':
        return {'primary': '#C9B1FF', 'secondary': '#9B7EDE'};
      case 'mint':
        return {'primary': '#95E1D3', 'secondary': '#6BCB9A'};
      case 'sky':
        return {'primary': '#87CEEB', 'secondary': '#5BA4CF'};
      default:
        return {'primary': '#B0BEC5', 'secondary': '#78909C'};
    }
  }
}
`;

const API_SERVICE_DART = `import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalog.dart';

class ApiService {
  static const String _baseUrl = '${API_BASE}';
  
  final http.Client _client;
  int _lastSyncVersion = 0;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Ambil katalog lengkap (atau incremental kalau since > 0)
  Future<CatalogResponse> fetchCatalog({int since = 0}) async {
    final uri = Uri.parse('\$_baseUrl/catalog?since=\$since');
    
    final response = await _client.get(
      uri,
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw ApiException(
        'Gagal mengambil katalog: \${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final catalog = CatalogResponse.fromJson(json);
    
    _lastSyncVersion = catalog.catalogVersion;
    return catalog;
  }

  /// Ambil playlist spesifik berdasarkan ID
  Future<Playlist?> fetchPlaylist(String playlistId) async {
    final catalog = await fetchCatalog();
    try {
      return catalog.playlists.firstWhere((p) => p.id == playlistId);
    } catch (_) {
      return null;
    }
  }

  /// Cek apakah ada update sejak versi tertentu
  Future<bool> hasUpdates({int sinceVersion = 0}) async {
    final catalog = await fetchCatalog(since: sinceVersion);
    return catalog.playlists.isNotEmpty;
  }

  /// Versi katalog terakhir yang di-sync
  int get lastSyncVersion => _lastSyncVersion;

  void dispose() {
    _client.close();
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  
  ApiException(this.message, {this.statusCode});
  
  @override
  String toString() => 'ApiException: \$message (status: \$statusCode)';
}
`;

const EXAMPLE_USAGE_DART = `import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../models/catalog.dart';

// Provider untuk ApiService
final apiServiceProvider = Provider<ApiService>((ref) {
  final api = ApiService();
  ref.onDispose(() => api.dispose());
  return api;
});

// Provider untuk fetch catalog
final catalogProvider = FutureProvider<CatalogResponse>((ref) async {
  final api = ref.watch(apiServiceProvider);
  return api.fetchCatalog();
});

// Contoh widget
class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(catalogProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('EUNA Playlists')),
      body: catalogAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: \$err')),
        data: (catalog) => ListView.builder(
          itemCount: catalog.playlists.length,
          itemBuilder: (context, index) {
            final playlist = catalog.playlists[index];
            return ListTile(
              title: Text(playlist.name),
              subtitle: Text('\${playlist.videos.length} video'),
              leading: CircleAvatar(
                backgroundColor: Color(0xFF\${playlist.accentColors['primary']?.replaceAll('#', '') ?? 'B0BEC5'}),
                child: Text(playlist.name[0]),
              ),
            );
          },
        ),
      ),
    );
  }
}
`;

// --- MAIN ---
async function main() {
  console.log('\n========================================');
  console.log('  🤖 AUTONOM: EUNA Model & Service Generator');
  console.log('========================================\n');

  // Cek apakah kita di root folder Flutter
  if (!fileExists('pubspec.yaml')) {
    error('pubspec.yaml tidak ditemukan! Jalankan script ini di root folder proyek Flutter.');
    process.exit(1);
  }

  log('Membuat direktori jika belum ada...');
  ensureDir(MODELS_DIR);
  ensureDir(SERVICES_DIR);

  console.log('');
  log('Men-generate file-file...');
  console.log('');

  // Generate catalog.dart
  await writeFileSafe(path.join(MODELS_DIR, 'catalog.dart'), CATALOG_DART);

  // Generate api_service.dart
  await writeFileSafe(path.join(SERVICES_DIR, 'api_service.dart'), API_SERVICE_DART);

  // Generate example usage
  const examplesDir = 'lib/examples';
  ensureDir(examplesDir);
  await writeFileSafe(path.join(examplesDir, 'playlist_screen.dart'), EXAMPLE_USAGE_DART);

  console.log('');
  console.log('========================================');
  success('🤖 AUTONOM selesai!');
  console.log('========================================');
  console.log('');
  console.log('📝 Langkah selanjutnya:');
  console.log('');
  console.log('   1. Jalankan build_runner untuk generate freezed files:');
  console.log('      dart run build_runner build --delete-conflicting-outputs');
  console.log('');
  console.log('   2. Import ApiService di kode Flutter kamu:');
  console.log("      import 'package:euna_safe_world/services/api_service.dart';");
  console.log("      import 'package:euna_safe_world/models/catalog.dart';");
  console.log('');
  console.log('   3. Lihat contoh penggunaan di:');
  console.log('      lib/examples/playlist_screen.dart');
  console.log('');
}

main().catch(err => {
  error(err.message);
  process.exit(1);
});