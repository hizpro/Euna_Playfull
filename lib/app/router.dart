import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/bubble_game/bubble_layer.dart';
import '../features/catalog/catalog_screen.dart';
import '../features/child_home/child_home_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/parent_control/parent_dashboard_screen.dart';
import '../features/parent_control/parent_shell.dart';
import '../features/parent_control/pin_gate_screen.dart';
import '../features/playlist/playlist_browse_screen.dart';
import '../features/screen_time/screen_time_screen.dart';
import '../features/session_ritual/ritual_screen.dart';
import '../features/settings/about_privacy_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/app_update/updates_screen.dart';
import '../features/video_player/video_player_screen.dart';
import '../features/waiting_play/waiting_screen.dart';
import '../features/youtube_player/youtube_player_screen.dart';
import '../core/database/database.dart';
import '../core/security/pin_hasher.dart';
import '../core/security/secure_storage.dart';
import '../core/platform/platform_channels.dart';

/// Provider for the application router.
final goRouterProvider = Provider<GoRouter>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  // `platform` is read to keep this provider rebuilt if the platform channels
  // provider is overridden (e.g. in tests).
  ref.watch(platformChannelsProvider);

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: false,
    redirect: (context, state) async {
      final path = state.matchedLocation;
      final isFirstRun = await secureStorage.isFirstRun();
      final hasPin = await secureStorage.hasParentPin();

      // First-run funnel: force setup wizard until PIN is set.
      if (isFirstRun && path != '/setup') {
        return '/setup';
      }
      // Parent routes require a recently-unlocked PIN (other than the gate).
      if (path.startsWith('/parent') && path != '/parent/pin') {
        final unlocked = await secureStorage.isParentUnlockedRecently();
        if (!hasPin || !unlocked) {
          return '/parent/pin';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const _SplashRedirect(),
      ),
      GoRoute(
        path: '/setup',
        name: 'setup',
        builder: (context, state) => const _SetupWizardScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => BubbleLayer(child: child),
        routes: [
          GoRoute(
            path: '/child',
            name: 'childHome',
            builder: (context, state) => const ChildHomeScreen(),
          ),
          GoRoute(
            path: '/child/playlist/:id',
            name: 'playlistBrowse',
            builder: (context, state) => PlaylistBrowseScreen(
              playlistId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/child/player/:videoId',
            name: 'videoPlayer',
            builder: (context, state) => VideoPlayerScreen(
              videoId: state.pathParameters['videoId']!,
            ),
          ),
          GoRoute(
            path: '/child/youtube/:videoId',
            name: 'youtubePlayer',
            builder: (context, state) => YouTubePlayerScreen(
              videoId: state.pathParameters['videoId']!,
            ),
          ),
          GoRoute(
            path: '/child/waiting',
            name: 'waiting',
            builder: (context, state) => const WaitingScreen(),
          ),
          GoRoute(
            path: '/child/ritual',
            name: 'ritual',
            builder: (context, state) => const RitualScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/parent/pin',
        name: 'parentPin',
        builder: (context, state) => const PinGateScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => ParentShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/parent',
            name: 'parentDashboard',
            builder: (context, state) => const ParentDashboardScreen(),
          ),
          GoRoute(
            path: '/parent/catalog',
            name: 'parentCatalog',
            builder: (context, state) => const CatalogScreen(),
          ),
          GoRoute(
            path: '/parent/sync',
            name: 'parentSync',
            builder: (context, state) => const CatalogScreen(),
          ),
          GoRoute(
            path: '/parent/downloads',
            name: 'parentDownloads',
            builder: (context, state) => const DownloadsScreen(),
          ),
          GoRoute(
            path: '/parent/updates',
            name: 'parentUpdates',
            builder: (context, state) => const UpdatesScreen(),
          ),
          GoRoute(
            path: '/parent/contacts',
            name: 'parentContacts',
            builder: (context, state) => const ScreenTimeScreen(),
          ),
          GoRoute(
            path: '/parent/screen-time',
            name: 'parentScreenTime',
            builder: (context, state) => const ScreenTimeScreen(),
          ),
          GoRoute(
            path: '/parent/settings',
            name: 'parentSettings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/parent/about',
            name: 'parentAbout',
            builder: (context, state) => const AboutPrivacyScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => _RouteErrorScreen(error: state.error),
  );
});

class _SplashRedirect extends ConsumerStatefulWidget {
  const _SplashRedirect();

  @override
  ConsumerState<_SplashRedirect> createState() => _SplashRedirectState();
}

class _SplashRedirectState extends ConsumerState<_SplashRedirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final storage = ref.read(secureStorageProvider);
      storage.isFirstRun().then((firstRun) {
        if (!mounted) return;
        if (firstRun) {
          context.go('/setup');
        } else {
          context.go('/child');
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Minimal multi-step setup wizard (first run). Collects PIN + optional
/// biometric enablement, then registers the device with the backend.
class _SetupWizardScreen extends ConsumerStatefulWidget {
  const _SetupWizardScreen();

  @override
  ConsumerState<_SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends ConsumerState<_SetupWizardScreen> {
  int _step = 0;
  String _pin = '';
  String _confirm = '';
  bool _biometric = false;
  bool _busy = false;

  Future<void> _finish() async {
    setState(() => _busy = true);
    final storage = ref.read(secureStorageProvider);
    final platform = ref.read(platformChannelsProvider);
    try {
      // Persist the salted PIN hash in AppSettings and mark the flag so the
      // router treats the parent gate as configured.
      final hash = PinHasher.hashWithRandomSalt(_pin);
      final settingsDao = ref.read(settingsDaoProvider);
      await settingsDao.setPinHash(hash.hash, hash.salt);
      await storage.setParentPin(_pin);
      await storage.markFirstRunComplete();
      if (_biometric) {
        try {
          await platform.authenticateBiometric();
        } catch (_) {
          // Biometric optional; ignore failure during setup.
        }
      }
      if (!mounted) return;
      context.go('/child');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan pertama - EUNA')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Stepper(
            currentStep: _step,
            onStepContinue: () async {
              if (_step == 1) {
                if (_pin.length != 4 || _pin != _confirm) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN harus 4 digit dan cocok.')),
                  );
                  return;
                }
              }
              if (_step < 2) {
                setState(() => _step += 1);
              } else {
                await _finish();
              }
            },
            onStepCancel: () {
              if (_step > 0) setState(() => _step -= 1);
            },
            steps: [
              Step(
                title: const Text('Selamat datang'),
                content: const Text(
                  'EUNA SAFE WORLD akan menyiapkan ruang aman untuk si kecil. '
                  'Anda akan membuat PIN orang tua untuk mengatur aplikasi.',
                ),
                isActive: _step >= 0,
              ),
              Step(
                title: const Text('PIN Orang Tua'),
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Buat PIN 4 digit (default disarankan: 1234).'),
                    const SizedBox(height: 12),
                    TextField(
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                      onChanged: (v) => setState(() => _pin = v),
                      decoration: const InputDecoration(labelText: 'PIN'),
                    ),
                    TextField(
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                      onChanged: (v) => setState(() => _confirm = v),
                      decoration: const InputDecoration(labelText: 'Konfirmasi PIN'),
                    ),
                  ],
                ),
                isActive: _step >= 1,
              ),
              Step(
                title: const Text('Biometrik (opsional)'),
                content: CheckboxListTile(
                  value: _biometric,
                  onChanged: (v) => setState(() => _biometric = v ?? false),
                  title: const Text('Aktifkan sidik jari untuk masuk Parent Mode'),
                ),
                isActive: _step >= 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteErrorScreen extends StatelessWidget {
  const _RouteErrorScreen({required this.error});
  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(error?.toString() ?? 'Rute tidak ditemukan'),
        ),
      ),
    );
  }
}
