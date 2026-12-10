import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/security/secure_storage.dart';
import '../../services/media/media_storage.dart';
import '../../widgets/common/large_button.dart';

/// About + Privacy screen: explains what's stored locally, what's sent to the
/// server, and offers a "Remove local data" button.
class AboutPrivacyScreen extends ConsumerWidget {
  const AboutPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Tentang & Privasi',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        const Text('EUNA SAFE WORLD'),
        const Text('Little moments. A safer little world.'),
        const Text('by hezekiahteam.com'),
        const SizedBox(height: 24),
        const _Section('Yang disimpan lokal di perangkat', [
          'Katalog video & playlist (SQLite)',
          'Status unduhan & progress',
          'Hash PIN orang tua (SHA-256 + salt)',
          'Token perangkat (Android Keystore via flutter_secure_storage)',
          'File video yang sudah diunduh (penyimpanan internal aplikasi)',
          'Riwayat sesi tontonan anak',
        ]),
        const _Section('Yang dikirim ke server', [
          'ID perangkat + token saat registrasi',
          'Header Authorization: Bearer + X-Device-Id di setiap permintaan',
          'ETag katalog untuk pengecekan perubahan (If-None-Match)',
          'Permintaan unduhan + laporan selesai',
          'Tidak ada video yang diunggah dari perangkat',
        ]),
        const SizedBox(height: 24),
        LargeButton(
          label: 'Hapus data lokal',
          icon: Icons.delete_forever,
          secondary: true,
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hapus semua data lokal?'),
                content: const Text(
                    'Ini akan menghapus katalog, unduhan, token, dan riwayat. '
                    'Tidak dapat dibatalkan.'),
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
            if (ok != true) return;
            await ref.read(downloadsDaoProvider).deleteAllJobs();
            await MediaStorage.wipeMedia();
            await ref.read(secureStorageProvider).wipeAll();
            if (context.mounted) {
              context.go('/setup');
            }
          },
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.items);
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          ...items.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('- '),
                    Expanded(child: Text(e)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
