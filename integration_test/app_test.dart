import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:integration_test/integration_test.dart';

import 'package:euna_safe_world/widgets/brand/brand_lockup.dart';
import 'package:euna_safe_world/widgets/characters/euna_widget.dart';
import 'package:euna_safe_world/widgets/characters/kiku_widget.dart';
import 'package:euna_safe_world/widgets/characters/turtle_widget.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('EUNA brand + characters render on a real device', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: const [
              BrandLockup(),
              EunaWidget(size: 120, waving: true),
              KikuWidget(size: 100, glowIntensity: 0.6),
              TurtleWidget(size: 100, yawning: false),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('EUNA'), findsOneWidget);
    expect(find.byType(EunaWidget), findsOneWidget);
    expect(find.byType(KikuWidget), findsOneWidget);
    expect(find.byType(TurtleWidget), findsOneWidget);
  });
}
