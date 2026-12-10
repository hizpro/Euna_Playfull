import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../models/catalog.dart';
final apiServiceProvider = Provider<ApiService>((ref) {
  final api = ApiService();
  ref.onDispose(() => api.dispose());
  return api;
});
final catalogProvider = FutureProvider<CatalogResponse>((ref) async {
  return ref.watch(apiServiceProvider).fetchCatalog();
});
Color _parseColor(String hex) {
  return Color(int.parse('FF' + hex.replaceAll('#', ''), radix: 16));
}
class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(catalogProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('EUNA Playlists')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (c) => ListView.builder(
          itemCount: c.playlists.length,
          itemBuilder: (_, i) {
            final p = c.playlists[i];
            final color = _parseColor(p.accentColors['primary'] ?? '#B0BEC5');
            return Card(margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: color, child: Text(p.name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${p.videos.length} video • ${p.accent}'),
                trailing: Icon(Icons.play_circle_fill, color: color),
              ),
            );
          },
        ),
      ),
    );
  }
}
