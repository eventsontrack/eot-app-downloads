import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/ui/ios_glass.dart';

void main() {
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
}
