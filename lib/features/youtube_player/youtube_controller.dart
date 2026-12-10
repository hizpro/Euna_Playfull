import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';

/// Resolves the youtube video id (source_ref) for a given catalog video id.
class YoutubeController extends StateNotifier<String?> {
  YoutubeController(this._ref) : super(null);
  final Ref _ref;

  Future<String?> load(String videoId) async {
    final video = await _ref.read(catalogDaoProvider).videoById(videoId);
    final ref = video?.sourceRef;
    state = ref;
    return ref;
  }
}

final youtubeControllerProvider =
    StateNotifierProvider<YoutubeController, String?>(
        (ref) => YoutubeController(ref));
