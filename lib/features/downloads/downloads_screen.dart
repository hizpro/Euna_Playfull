import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/database/database.dart';
import '../../core/theme/colors.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/large_button.dart';
import '../../widgets/common/toggle_switch.dart';
import '../../services/media/download_manager.dart';
import 'downloads_controller.dart';

/// Parent downloads queue + storage management.
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  bool _wifiOnly = AppConfig.wifiOnlyDownloadsDefault;
  int _storageLimitMb = AppConfig.storageLimitMb;

  @override
  Widget build(BuildContext context) {
    final jobsAsync = ref.watch(downloadsJobsProvider);
    final storageAsync = ref.watch(downloadsStorageProvider);
    final controller = ref.watch(downloadsControllerProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Unduhan', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        storageAsync.when(
          data: (bytes) {
            final usedMb = bytes ~/ (1024 * 1024);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terpakai: ${TimeFormat.bytes(bytes)} / '
                  '${_storageLimitMb} MB',
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (usedMb / _storageLimitMb).clamp(0.0, 1.0),
                  backgroundColor: EunaColors.warmCreamDeep,
                  color: EunaColors.skyBlueDeep,
                ),
              ],
            );
          },
          loading: () => const Text('Memuat penyimpanan...'),
          error: (_, __) => const Text('Gagal memuat penyimpanan'),
        ),
        const SizedBox(height: 16),
        ToggleSwitch(
          label: 'Unduh hanya via Wi-Fi',
          value: _wifiOnly,
          onChanged: (v) => setState(() => _wifiOnly = v),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Batas penyimpanan: '),
            Text('${_storageLimitMb} MB'),
          ],
        ),
        Slider(
          min: 256,
          max: 4096,
          divisions: 15,
          value: _storageLimitMb.toDouble(),
          onChanged: (v) => setState(() => _storageLimitMb = v.toInt()),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: LargeButton(
                label: 'Unduh semua',
                icon: Icons.cloud_download,
                size: 56,
                onPressed: () => controller.downloadAllEnabled(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LargeButton(
                label: 'Hapus semua',
                icon: Icons.delete_sweep,
                size: 56,
                secondary: true,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Hapus semua unduhan?'),
                      content: const Text(
                          'Semua file video lokal akan dihapus. Anak tidak '
                          'bisa menonton hingga diunduh ulang.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await controller.deleteAll();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Antrean', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        jobsAsync.when(
          data: (jobs) {
            if (jobs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada unduhan.'),
              );
            }
            return Column(
              children: jobs.map(_jobTile).toList(),
            );
          },
          loading: () => const CircularProgressIndicator(),
          error: (e, _) => Text('Gagal memuat: $e'),
        ),
      ],
    );
  }

  Widget _jobTile(DownloadJob job) {
    final state = _parseState(job.state);
    return ListTile(
      leading: const Icon(Icons.movie),
      title: Text(job.videoId),
      subtitle: Row(
        children: [
          _StateBadge(state: state),
          const SizedBox(width: 8),
          if (job.totalBytes != null && job.totalBytes! > 0)
            Text(TimeFormat.bytes(job.downloadedBytes) +
                ' / ' +
                TimeFormat.bytes(job.totalBytes!)),
        ],
      ),
      trailing: job.state == 'failed' || job.state == 'waiting'
          ? IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                await ref
                    .read(downloadsControllerProvider)
                    .enqueueOne(job.videoId);
              },
            )
          : null,
    );
  }

  DownloadState _parseState(String name) {
    return DownloadState.values.firstWhere(
      (e) => e.name == name,
      orElse: () => DownloadState.waiting,
    );
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.state});
  final DownloadState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      DownloadState.done => EunaColors.mintDeep,
      DownloadState.downloading => EunaColors.skyBlueDeep,
      DownloadState.verifying => EunaColors.lilacDeep,
      DownloadState.failed => EunaColors.coralDeep,
      DownloadState.blockedStorage => EunaColors.coralDeep,
      DownloadState.queued => EunaColors.sunnyYellowDeep,
      DownloadState.waiting => EunaColors.softNavy.withValues(alpha: 0.4),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        state.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
