import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/data/eot_account_api.dart';
import 'package:eot_native/data/eot_auth.dart';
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

  testWidgets('signed-in profile exposes editable cloud profile and achievement settings', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final snapshot = EotAccountSnapshot(
      savedEventIds: <String>{},
      savedEvents: const <Map<String, dynamic>>[],
      followedArtistIds: <String>{},
      profile: <String, dynamic>{
        'bio': '',
        'city': '',
        'favoriteGenres': <String>[],
        'favoriteArtists': <String>[],
        'showCity': false,
        'showFavorites': false,
        'showAchievements': true,
        'themeKey': 'midnight',
        'accentKey': 'purple',
        'cardStyle': 'showcase',
        'showPoints': false,
        'showWeeklyWins': true,
        'showEarnedBadges': true,
        'showStreak': false,
        'featuredAchievementKey': '',
        'pinnedAchievements': <String>[],
      },
      achievementSettings: <String, dynamic>{
        'themeKey': 'midnight',
        'accentKey': 'purple',
        'cardStyle': 'showcase',
        'showPoints': false,
        'showWeeklyWins': true,
        'showEarnedBadges': true,
        'showStreak': false,
      },
      points: <String, dynamic>{'linked': false},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            user: const EotAuthUser(
              id: 5,
              email: 'member@example.com',
              displayName: 'EOT Member',
              role: 'user',
            ),
            authBusy: false,
            onSignIn: _noOp,
            onSignOut: _noOp,
            accountSnapshot: snapshot,
            accountSyncing: false,
            onSaveProfile: _noOpSave,
            onSaveAchievementSettings: _noOpSave,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit your EOT profile'), findsOneWidget);
    expect(find.text('Save member profile to EOT'), findsOneWidget);
    expect(find.text('Achievement profile'), findsOneWidget);
    expect(find.text('Save achievement preferences'), findsOneWidget);

    final bioField = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == 'Bio',
    );
    await tester.enterText(bioField, 'Unsaved profile draft');

    final refreshedSnapshot = EotAccountSnapshot(
      savedEventIds: <String>{},
      savedEvents: const <Map<String, dynamic>>[],
      followedArtistIds: <String>{},
      profile: <String, dynamic>{
        ...snapshot.profile,
        'bio': 'Updated on the EOT website',
      },
      achievementSettings: <String, dynamic>{
        ...snapshot.achievementSettings,
        'themeKey': 'silver',
      },
      points: <String, dynamic>{'linked': false},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            user: const EotAuthUser(
              id: 5,
              email: 'member@example.com',
              displayName: 'EOT Member',
              role: 'user',
            ),
            authBusy: false,
            onSignIn: _noOp,
            onSignOut: _noOp,
            accountSnapshot: refreshedSnapshot,
            accountSyncing: false,
            onSaveProfile: _noOpSave,
            onSaveAchievementSettings: _noOpSave,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(bioField).controller!.text, 'Unsaved profile draft');
    expect(find.text('Metallic silver'), findsOneWidget);
  });

}
