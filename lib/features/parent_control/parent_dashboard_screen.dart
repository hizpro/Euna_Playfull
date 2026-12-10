import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/euna_card.dart';
import '../child_home/child_home_controller.dart';
import '../downloads/downloads_controller.dart';

/// Parent dashboard: at-a-glance counts + quick links.
class ParentDashboardScreen extends ConsumerWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(enabledPlaylistsProvider);
    final storageAsync = ref.watch(downloadsStorageProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Dashboard',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        playlistsAsync.when(
          data: (playlists) => _StatCard(
            label: 'Playlist diaktifkan',
            value: '${playlists.length}',
            icon: Icons.collections_bookmark_outlined,
            onTap: () => context.push('/parent/catalog'),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Gagal memuat playlist'),
        ),
        const SizedBox(height: 12),
        storageAsync.when(
          data: (bytes) => _StatCard(
            label: 'Penyimpanan terpakai',
            value: TimeFormat.bytes(bytes),
            icon: Icons.storage,
            onTap: () => context.push('/parent/downloads'),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Gagal memuat penyimpanan'),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickAction(
              label: 'Sinkron sekarang',
              icon: Icons.sync,
              onTap: () => context.push('/parent/sync'),
            ),
            _QuickAction(
              label: 'Kelola unduhan',
              icon: Icons.download,
              onTap: () => context.push('/parent/downloads'),
            ),
            _QuickAction(
              label: 'Cek pembaruan',
              icon: Icons.system_update,
              onTap: () => context.push('/parent/updates'),
            ),
            _QuickAction(
              label: 'Waktu layar',
              icon: Icons.schedule,
              onTap: () => context.push('/parent/screen-time'),
            ),
            _QuickAction(
              label: 'Pengaturan',
              icon: Icons.settings,
              onTap: () => context.push('/parent/settings'),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return EunaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      background: EunaColors.warmCreamDeep,
      child: Row(
        children: [
          Icon(icon, size: 32, color: EunaColors.skyBlueDeep),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              Text(value,
                  style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: EunaCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        background: EunaColors.skyBlue.withValues(alpha: 0.3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: EunaColors.skyBlueDeep, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
