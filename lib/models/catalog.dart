import 'package:freezed_annotation/freezed_annotation.dart';
part 'catalog.freezed.dart';
part 'catalog.g.dart';
@freezed
class CatalogResponse with _$CatalogResponse {
  const factory CatalogResponse({
    @JsonKey(name: 'catalog_version') required int catalogVersion,
    required List<Playlist> playlists,
  }) = _CatalogResponse;
  factory CatalogResponse.fromJson(Map<String, dynamic> json) => _$CatalogResponseFromJson(json);
}
@freezed
class Playlist with _$Playlist {
  const factory Playlist({
    required String id, required String name, String? description,
    @JsonKey(name: 'sort_order') required int sortOrder,
    required String accent,
    @JsonKey(name: 'added_in_version') required int addedInVersion,
    @JsonKey(name: 'video_ids') required List<String> videoIds,
    @Default(<Video>[]) List<Video> videos,
  }) = _Playlist;
  factory Playlist.fromJson(Map<String, dynamic> json) => _$PlaylistFromJson(json);
}
@freezed
class Video with _$Video {
  const factory Video({
    required String id, required String title, String? description,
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
  factory Video.fromJson(Map<String, dynamic> json) => _$VideoFromJson(json);
}
extension VideoSourceX on Video {
  bool get isYouTube => sourceType == 'youtube';
  bool get isCdn => sourceType == 'cdn';
  String get displayUrl => cdnUrl ?? youtubeId ?? '';
  String get formattedDuration {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }
}
extension PlaylistAccentX on Playlist {
  Map<String, String> get accentColors {
    switch (accent.toLowerCase()) {
      case 'sunny': return {'primary': '#FFD93D', 'secondary': '#FF6B6B'};
      case 'lilac': return {'primary': '#C9B1FF', 'secondary': '#9B7EDE'};
      case 'mint':  return {'primary': '#95E1D3', 'secondary': '#6BCB9A'};
      case 'sky':   return {'primary': '#87CEEB', 'secondary': '#5BA4CF'};
      default:      return {'primary': '#B0BEC5', 'secondary': '#78909C'};
    }
  }
}
