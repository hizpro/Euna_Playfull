import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/database/database.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/platform/platform_channels.dart';

/// Wraps a [VideoPlayerController] for a single local CDN video.
class PlayerController {
  PlayerController(this._ref, this.video);

  final Ref _ref;
  final Video video;

  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _secureSet = false;

  bool get isInitialized => _initialized;
  VideoPlayerController? get inner => _controller;

  Future<void> initialize() async {
    if (video.sourceType != 'cdn') {
      throw const ApiException('Video ini bukan tipe CDN', statusCode: 0);
    }
    if (!video.isOfflineAvailable) {
      throw const MissingStateException('Video belum tersimpan di perangkat');
    }

    final file = await _resolveLocalFile();
    if (file == null) {
      throw const MissingStateException('Berkas video tidak ditemukan');
    }

    _controller = VideoPlayerController.file(file);
    await _controller!.initialize();
    _initialized = true;

    // Apply FLAG_SECURE if enabled.
    try {
      final platform = _ref.read(platformChannelsProvider);
      await platform.setSecureFlag(true);
      _secureSet = true;
    } catch (_) {
      // Best effort.
    }
  }

  Future<io.File?> _resolveLocalFile() async {
    final downloads = _ref.read(downloadsDaoProvider);
    final job = await downloads.jobForVideo(video.id);
    if (job?.localPath == null) return null;
    return io.File(job!.localPath!);
  }

  void play() => _controller?.play();
  void pause() => _controller?.pause();
  void seekTo(Duration position) => _controller?.seekTo(position);
  void setVolume(double v) => _controller?.setVolume(v);

  void replay() {
    _controller?.seekTo(Duration.zero);
    _controller?.play();
  }

  Future<void> dispose() async {
    if (_secureSet) {
      try {
        await _ref.read(platformChannelsProvider).setSecureFlag(false);
      } catch (_) {}
    }
    await _controller?.dispose();
    _initialized = false;
  }

  Future<void> recordWatch({required int watchedSeconds}) async {
    try {
      final usage = _ref.read(usageDaoProvider);
      await usage.recordWatch(
          videoId: video.id, watchedSeconds: watchedSeconds);
    } catch (e) {
      debugPrint('EUNA recordWatch failed: $e');
    }
  }
}

/// Per-video provider family. Returns a controller for the given [Video].
final playerControllerProvider = Provider.family<PlayerController, Video>(
    (ref, video) => PlayerController(ref, video));
