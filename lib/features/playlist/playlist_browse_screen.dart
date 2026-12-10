import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/characters/euna_widget.dart';
import '../../widgets/common/euna_card.dart';
import 'video_card.dart';
import '../child_home/child_home_controller.dart';

/// Lists the videos in a single playlist and routes to the player.
class PlaylistBrowseScreen extends ConsumerWidget {
  const PlaylistBrowseScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videosAsync = ref.watch(_playlistVideosProvider(playlistId));
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: EunaColors.softNavy),
                    iconSize: 32,
                    onPressed: () => context.go('/child'),
                    tooltip: 'Kembali',
                  ),
                  const Expanded(child: SizedBox.shrink()),
                  EunaWidget(size: 64, waving: false),
                ],
              ),
            ),
            Expanded(
              child: videosAsync.when(
                data: (videos) {
                  if (videos.isEmpty) {
                    return const Center(child: Text('Belum ada video di sini.'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    itemCount: videos.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: EunaDimensions.space12),
                    itemBuilder: (context, i) {
                      final v = videos[i];
                      return VideoCard(
                        video: v,
                        onTap: () {
                          if (v.sourceType == 'youtube') {
                            context.push('/child/youtube/${v.id}');
                          } else if (v.isOfflineAvailable) {
                            context.push('/child/player/${v.id}');
                          } else {
                            context.push('/child/waiting');
                          }
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Gagal memuat: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _playlistVideosProvider =
    FutureProvider.family<List<Video>, String>((ref, playlistId) async {
  final dao = ref.watch(catalogDaoProvider);
  return dao.videosForPlaylist(playlistId);
});
