import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/errors/app_exceptions.dart';
import 'player_controls.dart';
import 'player_controller.dart';

/// Local CDN video player. Routes to /child/waiting if the video isn't
/// downloaded yet, and to /child/youtube for youtube source_type.
class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({super.key, required this.videoId});

  final String videoId;

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  PlayerController? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final video = await ref.read(catalogDaoProvider).videoById(widget.videoId);
    if (video == null) {
      setState(() {
        _loading = false;
        _error = 'Video tidak ditemukan di katalog lokal.';
      });
      return;
    }
    if (video.sourceType == 'youtube') {
      if (mounted) {
        context.go('/child/youtube/${video.id}');
      }
      return;
    }
    if (!video.isOfflineAvailable) {
      if (mounted) {
        context.go('/child/waiting');
      }
      return;
    }
    final controller = ref.read(playerControllerProvider(video));
    try {
      await controller.initialize();
      setState(() {
        _controller = controller;
        _loading = false;
      });
      controller.play();
    } on AppException catch (e) {
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EunaColors.softNavyDeep,
      body: SafeArea(
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: EunaColors.warmCream),
          ),
        ),
      );
    }
    final inner = _controller?.inner;
    if (inner == null || !inner.value.isInitialized) {
      return const Center(
        child: Text(
          'Video belum siap.',
          style: TextStyle(color: EunaColors.warmCream),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: inner.value.aspectRatio,
            child: VideoPlayer(inner),
          ),
        ),
        PlayerControls(
          controller: inner,
          onBack: () => context.go('/child'),
        ),
      ],
    );
  }
}
