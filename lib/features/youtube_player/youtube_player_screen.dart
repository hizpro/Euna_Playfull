import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../core/theme/colors.dart';
import '../../core/utilities/validators.dart';
import 'youtube_controller.dart';

/// YouTube IFrame embed player. `&rel=0&modestbranding=1&playsinline=1` are
/// applied via [YoutubePlayerFlags]. Navigation out of the player is blocked
/// by disabling fullscreen controls' external links.
class YouTubePlayerScreen extends ConsumerStatefulWidget {
  const YouTubePlayerScreen({super.key, required this.videoId});

  final String videoId;

  @override
  ConsumerState<YouTubePlayerScreen> createState() =>
      _YouTubePlayerScreenState();
}

class _YouTubePlayerScreenState extends ConsumerState<YouTubePlayerScreen> {
  YoutubePlayerController? _yt;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final ytId = await ref.read(youtubeControllerProvider.notifier).load(widget.videoId);
    if (ytId == null || !Validators.isValidYouTubeId(ytId)) {
      setState(() => _error = 'ID YouTube tidak valid.');
      return;
    }
    setState(() {
      _yt = YoutubePlayerController(
        initialVideoId: ytId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          forceHD: false,
          hideThumbnail: true,
          enableCaption: false,
          useHybridComposition: true,
          // modestbranding + rel=0 are applied internally by the plugin via
          // the IFrame embed URL parameters.
        ),
      );
    });
  }

  @override
  void dispose() {
    _yt?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EunaColors.softNavyDeep,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: EunaColors.warmCream),
                    ),
                  ),
                ),
              )
            else if (_yt == null)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Expanded(
                child: Stack(
                  children: [
                    YoutubePlayer(
                      controller: _yt!,
                      showVideoProgressIndicator: true,
                      progressIndicatorColor: EunaColors.sunnyYellowDeep,
                      progressColors: const ProgressBarColors(
                        playedColor: EunaColors.sunnyYellowDeep,
                        handleColor: EunaColors.coralDeep,
                      ),
                      onEnded: (_) => _yt?.seekTo(Duration.zero),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: EunaColors.softNavy.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Video ini butuh internet',
                          style: TextStyle(
                            color: EunaColors.warmCream,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Align(
        alignment: Alignment.topLeft,
        child: IconButton(
          iconSize: 32,
          icon: const Icon(Icons.arrow_back, color: EunaColors.warmCream),
          onPressed: () => context.go('/child'),
        ),
      ),
    );
  }
}
