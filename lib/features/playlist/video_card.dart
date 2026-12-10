import 'package:flutter/material.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/euna_card.dart';

/// One video row inside a playlist browse screen.
class VideoCard extends StatelessWidget {
  const VideoCard({
    super.key,
    required this.video,
    required this.onTap,
  });

  final Video video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isYoutube = video.sourceType == 'youtube';
    return EunaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      background: EunaColors.warmCreamDeep,
      child: Row(
        children: [
          _Thumbnail(video: video),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  video.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: EunaColors.softNavy,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      isYoutube ? Icons.cloud_outlined : Icons.download_done,
                      size: 14,
                      color: isYoutube
                          ? EunaColors.lilacDeep
                          : EunaColors.mintDeep,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isYoutube
                          ? 'Butuh internet'
                          : (video.isOfflineAvailable
                              ? 'Tersimpan'
                              : 'Belum tersimpan'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: EunaColors.softNavy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      TimeFormat.duration(video.durationSeconds),
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            EunaColors.softNavy.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.play_circle_fill,
              color: EunaColors.skyBlueDeep, size: 36),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.video});
  final Video video;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(EunaDimensions.radiusSmall),
      child: SizedBox(
        width: 96,
        height: 64,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (video.thumbnailPath != null)
              Image.network(
                video.thumbnailPath!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            else if (video.thumbnailUrl != null)
              Image.network(
                video.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            else
              _placeholder(),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: EunaColors.skyBlue.withValues(alpha: 0.3),
        child: const Icon(Icons.movie, color: EunaColors.warmCream),
      );
}
