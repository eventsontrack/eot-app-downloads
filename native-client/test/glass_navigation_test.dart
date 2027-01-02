import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/ui/ios_glass.dart';

void main() {
  testWidgets('iOS glass capsule exposes all five destinations and selects Saved', (tester) async {
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: EotGlassBottomNavigation(
            selectedIndex: 0,
            onDestinationSelected: (index) => selected = index,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Discover', 'Saved', 'Achievements', 'Updates', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('eot-glass-selected-indicator')), findsOneWidget);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets('macOS glass rail retains all five desktop destinations', (tester) async {
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 116,
              height: 640,
              child: EotGlassNavigationRail(
                selectedIndex: 0,
                onDestinationSelected: (index) => selected = index,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Discover', 'Saved', 'Achievements', 'Updates', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('eot-glass-rail-selected-indicator')), findsOneWidget);

    await tester.tap(find.text('Updates'));
    await tester.pumpAndSettle();
    expect(selected, 3);
  });

  testWidgets('high-contrast glass uses a solid fallback without a reflective sweep', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(12),
              child: EotFrostedSurface(
                child: SizedBox(width: 160, height: 80),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('eot-glass-sheen')), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('glass selection uses immediate movement when reduced motion is enabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            bottomNavigationBar: EotGlassBottomNavigation(
              selectedIndex: 2,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final indicator = tester.widget<AnimatedAlign>(
      find.byKey(const ValueKey('eot-glass-indicator-align')),
    );
    expect(indicator.duration, Duration.zero);
    expect(find.byKey(const ValueKey('eot-glass-selected-indicator')), findsOneWidget);
  });
}
