import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../widgets/characters/turtle_widget.dart';
import '../../widgets/common/euna_card.dart';

/// A single playlist card on the child home grid.
class PlaylistCard extends StatelessWidget {
  const PlaylistCard({super.key, required this.playlist, required this.index});

  final Playlist playlist;
  final int index;

  @override
  Widget build(BuildContext context) {
    final gradient = EunaColors.gradientFor(index);
    return EunaCard(
      onTap: () =>
          context.go('/child/playlist/${playlist.id}'),
      gradient: gradient,
      padding: const EdgeInsets.all(EunaDimensions.space16),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -16,
            child: Opacity(
              opacity: 0.9,
              child: TurtleWidget(size: 80, yawning: false),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  playlist.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: EunaColors.warmCream,
                    height: 1.1,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (playlist.description != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    playlist.description!,
                    style: TextStyle(
                      fontSize: 12,
                      color: EunaColors.warmCream.withValues(alpha: 0.85),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
