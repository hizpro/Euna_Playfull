import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/colors.dart';
import '../../core/utilities/time_format.dart';
import '../../widgets/common/large_button.dart';
import 'update_controller.dart';

class UpdatesScreen extends ConsumerStatefulWidget {
  const UpdatesScreen({super.key});

  @override
  ConsumerState<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends ConsumerState<UpdatesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updateControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateControllerProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pembaruan', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        _row('Versi terpasang', state.installedVersion ?? '-'),
        _row('Versi terbaru', state.latest?.version ?? '-'),
        if (state.latest != null)
          _row('Ukuran', TimeFormat.bytes(state.latest!.sizeBytes)),
        if (state.latest != null)
          _row('Dirilis', state.latest!.releasedAt.toLocal().toString()),
        const SizedBox(height: 16),
        if (state.loading)
          const Center(child: CircularProgressIndicator())
        else if (state.error != null)
          Text('Gagal memeriksa pembaruan: ${state.error}',
              style: const TextStyle(color: EunaColors.coralDeep))
        else if (!state.hasUpdate)
          const Text('Aplikasi sudah versi terbaru.'),
        if (state.latest?.releaseNotes.isNotEmpty == true) ...[
          const SizedBox(height: 16),
          const Text('Catatan rilis',
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(state.latest!.releaseNotes),
        ],
        const SizedBox(height: 24),
        if (state.hasUpdate)
          LargeButton(
            label: state.installing ? 'Memasang...' : 'Perbarui sekarang',
            icon: Icons.system_update,
            onPressed: state.installing
                ? null
                : () => ref.read(updateControllerProvider.notifier).installNow(),
          ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 140,
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
