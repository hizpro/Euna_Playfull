import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/security/secure_storage.dart';
import 'api_endpoints.dart';
import 'api_errors.dart';

/// Strongly-typed device registration response.
class DeviceRegistration {
  const DeviceRegistration({
    required this.deviceId,
    required this.deviceToken,
    required this.registeredAt,
  });
  final String deviceId;
  final String deviceToken;
  final DateTime registeredAt;

  factory DeviceRegistration.fromJson(Map<String, dynamic> json) =>
      DeviceRegistration(
        deviceId: json['device_id'] as String,
        deviceToken: json['device_token'] as String,
        registeredAt: DateTime.tryParse(json['registered_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// One video in the catalog payload.
class CatalogVideo {
  const CatalogVideo({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    required this.sourceType,
    required this.sourceRef,
    this.durationSeconds = 0,
    this.sizeBytes,
    this.sha256,
    this.publishedAt,
  });
  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final String sourceType; // 'cdn' | 'youtube'
  final String sourceRef;
  final int durationSeconds;
  final int? sizeBytes;
  final String? sha256;
  final DateTime? publishedAt;

  factory CatalogVideo.fromJson(Map<String, dynamic> j) => CatalogVideo(
        id: j['id'] as String,
        title: j['title'] as String,
        description: j['description'] as String?,
        thumbnailUrl: j['thumbnail_url'] as String?,
        sourceType: j['source_type'] as String,
        sourceRef: j['source_ref'] as String,
        durationSeconds: (j['duration_seconds'] as num?)?.toInt() ?? 0,
        sizeBytes: (j['size_bytes'] as num?)?.toInt(),
        sha256: j['sha256'] as String?,
        publishedAt: DateTime.tryParse(j['published_at'] as String? ?? ''),
      );
}

class CatalogPlaylist {
  const CatalogPlaylist({
    required this.id,
    required this.name,
    this.description,
    this.sortOrder = 0,
    this.videoIds = const [],
  });
  final String id;
  final String name;
  final String? description;
  final int sortOrder;
  final List<String> videoIds;

  factory CatalogPlaylist.fromJson(Map<String, dynamic> j) => CatalogPlaylist(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String?,
        sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
        videoIds: (j['video_ids'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
      );
}

/// Result of `GET /catalog`. `etag` is the response header for caching.
class CatalogResponse {
  const CatalogResponse({
    required this.catalogVersion,
    required this.playlists,
    required this.videos,
    required this.etag,
  });
  final int catalogVersion;
  final List<CatalogPlaylist> playlists;
  final List<CatalogVideo> videos;
  final String etag;
}

/// Per-video lease returned by `POST /downloads/request`.
class DownloadLease {
  const DownloadLease({
    required this.videoId,
    required this.leaseId,
    required this.expiresAt,
    required this.signedUrl,
    required this.sizeBytes,
    required this.sha256,
  });
  final String videoId;
  final String leaseId;
  final DateTime expiresAt;
  final String signedUrl;
  final int sizeBytes;
  final String sha256;

  factory DownloadLease.fromJson(Map<String, dynamic> j) => DownloadLease(
        videoId: j['video_id'] as String,
        leaseId: j['lease_id'] as String,
        expiresAt: DateTime.tryParse(j['expires_at'] as String? ?? '') ??
            DateTime.now().add(AppConfig.signedUrlTtl),
        signedUrl: j['signed_url'] as String,
        sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
        sha256: j['sha256'] as String? ?? '',
      );
}

class DownloadRequestResult {
  const DownloadRequestResult({
    this.status = 'unknown',
    this.leases = const [],
    this.retryAfterSeconds,
    this.refusals = const [],
  });
  final String status; // 'granted' | 'queued' | 'refused'
  final List<DownloadLease> leases;
  final int? retryAfterSeconds;
  final List<Refusal> refusals;
}

class AppLatest {
  const AppLatest({
    required this.version,
    required this.versionCode,
    required this.apkUrl,
    required this.sizeBytes,
    required this.sha256,
    required this.minSupportedVersion,
    required this.releaseNotes,
    required this.releasedAt,
  });
  final String version;
  final int versionCode;
  final String apkUrl;
  final int sizeBytes;
  final String sha256;
  final String minSupportedVersion;
  final String releaseNotes;
  final DateTime releasedAt;

  factory AppLatest.fromJson(Map<String, dynamic> j) => AppLatest(
        version: j['version'] as String,
        versionCode: (j['version_code'] as num?)?.toInt() ?? 0,
        apkUrl: j['apk_url'] as String,
        sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
        sha256: j['sha256'] as String? ?? '',
        minSupportedVersion: j['min_supported_version'] as String? ?? '0.0.0',
        releaseNotes: j['release_notes'] as String? ?? '',
        releasedAt: DateTime.tryParse(j['released_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Dio-based HTTP client for the EUNA backend.
class ApiClient {
  ApiClient({Dio? dio, SecureStorage? secureStorage})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              headers: {
                'Accept': 'application/json',
                'User-Agent': 'EUNA-SafeWorld/1.0 (Android)',
              },
            )),
        _secureStorage = secureStorage ?? SecureStorage() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _secureStorage.getDeviceToken();
        final deviceId = await _secureStorage.getDeviceId();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        if (deviceId != null) {
          options.headers['X-Device-Id'] = deviceId;
        }
        handler.next(options);
      },
      onError: (e, handler) {
        debugPrint('EUNA API error: ${e.requestOptions.uri} -> ${e.message}');
        handler.next(e);
      },
    ));
  }

  final Dio _dio;
  final SecureStorage _secureStorage;

  // ---- /devices/register -------------------------------------------------

  Future<DeviceRegistration> registerDevice() async {
    final deviceInfo = DeviceInfoPlugin();
    String model = 'unknown';
    String osVersion = 'unknown';
    String manufacturer = 'unknown';
    try {
      final info = await deviceInfo.androidInfo;
      model = info.model;
      osVersion = info.version.release;
      manufacturer = info.manufacturer;
    } catch (_) {
      // Best effort - device_info may fail on some emulators.
    }

    try {
      final res = await _dio.post(
        ApiEndpoints.devicesRegister,
        data: {
          'platform': 'android',
          'model': model,
          'manufacturer': manufacturer,
          'os_version': osVersion,
          'app_version': '1.0.0',
        },
      );
      return DeviceRegistration.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException(
        e.message ?? 'registerDevice failed',
        statusCode: e.response?.statusCode ?? 0,
        cause: e,
      );
    }
  }

  // ---- /catalog ----------------------------------------------------------

  /// Fetches the catalog. Throws [NotModifiedException] when the server
  /// returns 304 (caller should skip applying the snapshot).
  Future<CatalogResponse> getCatalog({int since = 0, String? etag}) async {
    try {
      final res = await _dio.get(
        ApiEndpoints.catalog,
        queryParameters: {'since': since},
        options: Options(
          headers: {
            if (etag != null) 'If-None-Match': etag,
          },
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      if (res.statusCode == 304) {
        throw const NotModifiedException();
      }
      if (res.statusCode != 200) {
        throw ApiException(
          'getCatalog failed',
          statusCode: res.statusCode ?? 0,
        );
      }
      final data = res.data as Map<String, dynamic>;
      return CatalogResponse(
        catalogVersion: (data['catalog_version'] as num?)?.toInt() ?? 0,
        playlists: (data['playlists'] as List<dynamic>? ?? const [])
            .map((e) => CatalogPlaylist.fromJson(e as Map<String, dynamic>))
            .toList(),
        videos: (data['videos'] as List<dynamic>? ?? const [])
            .map((e) => CatalogVideo.fromJson(e as Map<String, dynamic>))
            .toList(),
        etag: res.headers.value('etag') ?? etag ?? '',
      );
    } on NotModifiedException {
      rethrow;
    } on AppException {
      rethrow;
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'getCatalog network error', cause: e);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  // ---- /downloads/request -----------------------------------------------

  Future<DownloadRequestResult> requestDownloads(List<String> videoIds) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.downloadsRequest,
        data: {
          'video_ids': videoIds,
        },
        options: Options(validateStatus: (s) => s != null && s < 500),
      );
      final data = res.data as Map<String, dynamic>;
      final status = data['status'] as String?;
      if (res.statusCode == 202 || status == 'queued') {
        final retry = (data['retry_after_seconds'] as num?)?.toInt() ?? 60;
        throw QueuedException(retryAfterSeconds: retry);
      }
      if (status == 'granted') {
        final leases = (data['leases'] as List<dynamic>? ?? const [])
            .map((e) => DownloadLease.fromJson(e as Map<String, dynamic>))
            .toList();
        final refused = (data['refused'] as List<dynamic>? ?? const [])
            .map((e) => Refusal(
                  videoId: (e as Map<String, dynamic>)['video_id'] as String,
                  reason:
                      (e as Map<String, dynamic>)['reason'] as String? ?? '',
                ))
            .toList();
        return DownloadRequestResult(
          status: 'granted',
          leases: leases,
          refusals: refused,
        );
      }
      throw ApiException('Unexpected downloads/request status: $status',
          statusCode: res.statusCode ?? 0);
    } on AppException {
      rethrow;
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'requestDownloads failed', cause: e);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  // ---- /downloads/complete ----------------------------------------------

  Future<bool> completeDownload({
    required String leaseId,
    required String videoId,
    required bool success,
    int bytesDownloaded = 0,
  }) async {
    try {
      await _dio.post(ApiEndpoints.downloadsComplete, data: {
        'lease_id': leaseId,
        'video_id': videoId,
        'success': success,
        'bytes_downloaded': bytesDownloaded,
      });
      return true;
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'completeDownload failed', cause: e);
    }
  }

  // ---- /app/latest -------------------------------------------------------

  Future<AppLatest> getAppLatest() async {
    try {
      final res = await _dio.get(ApiEndpoints.appLatest);
      return AppLatest.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw NetworkException(e.message ?? 'getAppLatest failed', cause: e);
    }
  }

  // ---- /health -----------------------------------------------------------

  Future<bool> getHealth() async {
    try {
      final res = await _dio.get(ApiEndpoints.health);
      final data = res.data as Map<String, dynamic>?;
      return data?['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(secureStorage: storage);
});
