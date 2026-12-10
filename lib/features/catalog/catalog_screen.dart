import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/euna_card.dart';
import '../../widgets/common/toggle_switch.dart';
import 'catalog_controller.dart';

/// Parent catalog management: list every playlist, toggle each on/off.
///
/// New playlists (added_in_version == catalog_version, i.e. unseen before)
/// show a "Baru" badge and default to OFF.
class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(allPlaylistsProvider);
    final versionAsync = ref.watch(catalogVersionProvider);
    final controller = ref.watch(catalogControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Katalog', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        versionAsync.when(
          data: (v) => Text('Versi katalog: $v'),
          loading: () => const Text('Memuat versi katalog...'),
          error: (_, __) => const Text('Gagal memuat versi katalog'),
        ),
        const SizedBox(height: 16),
        playlistsAsync.when(
          data: (playlists) => Column(
            children: playlists.map((p) {
              final version = versionAsync.maybeWhen(
                  data: (v) => v, orElse: () => 0);
              final isNew = p.addedInVersion >= version;
              return Padding(
                padding: const EdgeInsets.only(bottom: EunaDimensions.space12),
                child: _PlaylistRow(
                  playlist: p,
                  isNew: isNew,
                  onToggle: (v) =>
                      controller.togglePlaylist(p.id, v),
                ),
              );
            }).toList(),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Gagal memuat: $e'),
        ),
      ],
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow({
    required this.playlist,
    required this.isNew,
    required this.onToggle,
  });

  final Playlist playlist;
  final bool isNew;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return EunaCard(
      padding: const EdgeInsets.all(12),
      background: EunaColors.warmCreamDeep,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: EunaColors.skyBlue.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(EunaDimensions.radiusSmall),
            ),
            child: const Icon(Icons.movie, color: EunaColors.softNavy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        playlist.name,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isNew) ...[
                      const SizedBox(width: 6),
                      _BaruBadge(),
                    ],
                  ],
                ),
                if (playlist.description != null)
                  Text(
                    playlist.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                Text(
                  'Urutan ${playlist.sortOrder} - '
                  'ditambahkan di versi ${playlist.addedInVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ToggleSwitch(value: playlist.enabledByParent, onChanged: onToggle),
        ],
      ),
    );
  }
}

class _BaruBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: EunaColors.sunnyYellowDeep,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Baru',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: EunaColors.softNavy,
        ),
      ),
    );
  }
}
