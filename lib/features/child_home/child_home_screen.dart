import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../widgets/brand/brand_lockup.dart';
import '../../widgets/characters/euna_widget.dart';
import '../../widgets/characters/kiku_widget.dart';
import '../emergency_call/emergency_call_button.dart';
import 'child_home_controller.dart';
import 'playlist_card.dart';

/// The child's landing screen. No app bar; warm cream background; the brand
/// lockup small at the top; EUNA waving in a corner; Kiku glowing softly.
class ChildHomeScreen extends ConsumerStatefulWidget {
  const ChildHomeScreen({super.key});

  @override
  ConsumerState<ChildHomeScreen> createState() => _ChildHomeScreenState();
}

class _ChildHomeScreenState extends ConsumerState<ChildHomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kikuGlow;

  @override
  void initState() {
    super.initState();
    _kikuGlow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(childHomeControllerProvider).ensureContentLoaded();
    });
  }

  @override
  void dispose() {
    _kikuGlow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(enabledPlaylistsProvider);
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Stack(
          children: [
            // Top-left brand lockup (compact).
            Positioned(
              top: 16,
              left: 16,
              child: BrandLockup(scale: 0.6, showTagline: false),
            ),

            // Top-right moon -> ritual.
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                iconSize: 40,
                padding: const EdgeInsets.all(12),
                icon: const Icon(Icons.nightlight_round,
                    color: EunaColors.lilacDeep),
                onPressed: () => context.push('/child/ritual'),
                tooltip: 'Waktu istirahat',
              ),
            ),

            // EUNA waving bottom-left.
            Positioned(
              left: 8,
              bottom: 8,
              child: EunaWidget(size: 96, waving: true),
            ),

            // Kiku glowing top-right (below the moon button).
            Positioned(
              right: 70,
              top: 4,
              child: AnimatedBuilder(
                animation: _kikuGlow,
                builder: (context, _) {
                  final t = _kikuGlow.value;
                  final glow = 0.5 + 0.2 * t;
                  return KikuWidget(size: 70, glowIntensity: glow);
                },
              ),
            ),

            // Main content: playlist grid.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  16, 90, 16, EunaDimensions.touchTarget + 24),
              child: playlistsAsync.when(
                data: (playlists) {
                  if (playlists.isEmpty) {
                    return _EmptyState();
                  }
                  return GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: playlists.length,
                    itemBuilder: (context, i) => PlaylistCard(
                      playlist: playlists[i],
                      index: i,
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (e, _) => _EmptyState(message: e.toString()),
              ),
            ),

            // Bottom-right lock -> parent PIN gate.
            Positioned(
              right: 12,
              bottom: 12,
              child: IconButton(
                iconSize: 32,
                padding: const EdgeInsets.all(14),
                icon: const Icon(Icons.lock_outline,
                    color: EunaColors.softNavy),
                onPressed: () => context.push('/parent/pin'),
                tooltip: 'Parent Mode',
              ),
            ),

            // Optional emergency call (parent-enabled).
            const Positioned(
              right: 12,
              bottom: 70,
              child: EmergencyCallButton(),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Belum ada video',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message ??
                  'Mintalah orang tua untuk memilih playlist di Parent Mode.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
