import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/screens/profile_screen.dart';

Future<void> _noOp() async {}

Future<Map<String, dynamic>> _noOpSave(Map<String, dynamic> values) async => values;

void main() {
  testWidgets('profile separates live cloud features from account-gated features', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            user: null,
            authBusy: false,
            onSignIn: _noOp,
            onSignOut: _noOp,
            accountSnapshot: null,
            accountSyncing: false,
            onSaveProfile: _noOpSave,
            onSaveAchievementSettings: _noOpSave,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Events, artists and tours'), findsOneWidget);
    expect(find.text('Public weekly leaderboard'), findsOneWidget);
    expect(find.text('Sign-in required'), findsOneWidget);
    expect(find.text('Personal profile and points'), findsOneWidget);
    expect(find.text('Saved events and artist follows'), findsOneWidget);
  });
}
