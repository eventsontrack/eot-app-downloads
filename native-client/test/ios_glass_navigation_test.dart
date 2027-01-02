import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/ui/ios_glass.dart';
import 'package:eot_native/ui/theme.dart';

void main() {
  test('glass chrome themes native action and segmented controls only on glass platforms', () {
    final glass = EotTheme.dark(glassChrome: true);
    expect(glass.filledButtonTheme.style, isNotNull);
    expect(glass.outlinedButtonTheme.style, isNotNull);
    expect(glass.textButtonTheme.style, isNotNull);
    expect(glass.iconButtonTheme.style, isNotNull);
    expect(glass.segmentedButtonTheme.style, isNotNull);

    final standard = EotTheme.dark();
    expect(standard.filledButtonTheme.style, isNull);
    expect(standard.outlinedButtonTheme.style, isNull);
    expect(standard.textButtonTheme.style, isNull);
    expect(standard.iconButtonTheme.style, isNull);
    expect(standard.segmentedButtonTheme.style, isNull);
  });

  testWidgets('iOS glass navigation exposes five destinations in the requested order', (tester) async {
    var selected = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          bottomNavigationBar: EotGlassBottomNavigation(
            selectedIndex: 0,
            onDestinationSelected: (index) => selected = index,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });

  testWidgets('macOS glass navigation rail exposes five destinations and selection', (tester) async {
    var selected = -1;
    await tester.binding.setSurfaceSize(const Size(900, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: Row(
            children: [
              EotGlassNavigationRail(
                selectedIndex: 0,
                onDestinationSelected: (index) => selected = index,
              ),
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Inbox'), findsNothing);
    expect(find.text('Draft'), findsNothing);

    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });
  testWidgets('iOS selected glass capsule animates smoothly between destinations', (tester) async {
    var selected = 0;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Scaffold(
              bottomNavigationBar: EotGlassBottomNavigation(
                selectedIndex: selected,
                onDestinationSelected: (index) => setState(() => selected = index),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 30));

    final indicator = find.byKey(const ValueKey('eot-glass-selected-indicator'));
    final start = tester.getCenter(indicator);
    rebuild(() => selected = 4);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    final middle = tester.getCenter(indicator);
    await tester.pump(const Duration(milliseconds: 320));
    final finish = tester.getCenter(indicator);

    expect((middle.dx - start.dx).abs(), greaterThan(1));
    expect((finish.dx - start.dx).abs(), greaterThan(120));
  });

  testWidgets('macOS selected glass capsule animates vertically between destinations', (tester) async {
    var selected = 0;
    late StateSetter rebuild;
    await tester.binding.setSurfaceSize(const Size(900, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Scaffold(
              body: Row(children: [
                EotGlassNavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: (index) => setState(() => selected = index),
                ),
                const Expanded(child: SizedBox()),
              ]),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 30));

    final indicator = find.byKey(const ValueKey('eot-glass-rail-selected-indicator'));
    final start = tester.getCenter(indicator);
    rebuild(() => selected = 4);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final middle = tester.getCenter(indicator);
    await tester.pump(const Duration(milliseconds: 330));
    final finish = tester.getCenter(indicator);

    expect((middle.dy - start.dy).abs(), greaterThan(1));
    expect((finish.dy - start.dy).abs(), greaterThan(120));
  });

  testWidgets('reduced motion removes the moving glass highlight', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: EotFrostedSurface(child: Text('Glass surface'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('eot-glass-sheen')), findsNothing);
    expect(find.text('Glass surface'), findsOneWidget);
  });

}


  testWidgets('iOS glass selection moves the same capsule and sweeps the rim on change', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Scaffold(
            bottomNavigationBar: EotGlassBottomNavigation(
              selectedIndex: selected,
              onDestinationSelected: (index) => setState(() => selected = index),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getRect(find.byKey(const ValueKey('eot-glass-selected-indicator')));

    await tester.tap(find.text('Achievements'));
    await tester.pump(const Duration(milliseconds: 110));
    final during = tester.getRect(find.byKey(const ValueKey('eot-glass-selected-indicator')));
    expect(during.center.dx, greaterThan(before.center.dx));
    expect(during.center.dx, lessThan(before.center.dx + 180));

    await tester.pumpAndSettle();
    final after = tester.getRect(find.byKey(const ValueKey('eot-glass-selected-indicator')));
    expect(after.center.dx, greaterThan(before.center.dx));
    expect(find.byKey(const ValueKey('eot-glass-sheen')), findsOneWidget);
  });

  testWidgets('glass reflection sweep is removed under reduced motion', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: EotFrostedSurface(child: SizedBox(width: 180, height: 60)),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('eot-glass-sheen')), findsNothing);
  });
}
