import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eot_native/data/models.dart';
import 'package:eot_native/screens/achievements_screen.dart';

void main() {
  testWidgets('achievements screen shows community ranks and account-gated milestones', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const leaderboard = EotWeeklyLeaderboard(
      weekStart: '2027-01-01',
      weekEnd: '2027-01-07',
      status: 'published',
      leaderboard: [
        EotWeeklyEntry(rank: 1, displayName: 'EOT Member', points: 120),
      ],
      winners: [],
      updatedAt: null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AchievementsScreen(leaderboard: leaderboard, accountPoints: null, accountSignedIn: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weekly leaderboard'), findsOneWidget);
    expect(find.text('EOT Member'), findsOneWidget);
    expect(find.text('120 pts'), findsOneWidget);
    expect(find.text('Sign in to view your EOT progress'), findsOneWidget);
    expect(find.text('Profile themes'), findsOneWidget);
  });

  testWidgets('achievements screen explains when no public leaderboard is published', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AchievementsScreen(leaderboard: null, accountPoints: null, accountSignedIn: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The weekly community ranking will appear here when the EOT service publishes it.'), findsOneWidget);
  });
}
