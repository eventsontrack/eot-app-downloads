import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/screens/profile_screen.dart';

void main() {
  testWidgets('profile separates live cloud features from account-gated features', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(leaderboard: null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Events, artists and tours'), findsOneWidget);
    expect(find.text('Public weekly leaderboard'), findsOneWidget);
    expect(find.text('Secure sign-in not connected'), findsOneWidget);
    expect(find.text('Personal profile and points'), findsOneWidget);
    expect(find.text('Saved events and artist follows'), findsOneWidget);
    expect(find.text('Your customizable achievement card'), findsOneWidget);
    expect(find.text('No public leaderboard entries for this week yet.'), findsOneWidget);
  });
}
