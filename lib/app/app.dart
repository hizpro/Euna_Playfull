import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme.dart';

/// Root widget for the EUNA SAFE WORLD application.
class EunaApp extends ConsumerWidget {
  const EunaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'EUNA SAFE WORLD',
      debugShowCheckedModeBanner: false,
      theme: eunaTheme,
      darkTheme: eunaNightTheme,
      routerConfig: router,
      builder: (context, child) {
        // Disable text scaling extremes so the child UI stays predictable.
        final media = MediaQuery.of(context);
        final clamped = media.copyWith(
          textScaler: TextScaler.linear(media.textScaler.scale(1.0).clamp(0.85, 1.3)),
        );
        return MediaQuery(
          data: clamped,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
