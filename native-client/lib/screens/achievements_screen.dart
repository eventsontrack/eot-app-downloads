import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({
    super.key,
    required this.leaderboard,
    required this.accountPoints,
    required this.accountSignedIn,
  });

  final EotWeeklyLeaderboard? leaderboard;
  final Map<String, dynamic>? accountPoints;
  final bool accountSignedIn;

  @override
  Widget build(BuildContext context) {
    final winners = leaderboard?.winners ?? const <EotWeeklyEntry>[];
    final entries = winners.isNotEmpty
        ? winners
        : (leaderboard?.leaderboard ?? const <EotWeeklyEntry>[]);

    return EotContentFrame(
      child: ListView(
        key: const PageStorageKey('achievements-list'),
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 34),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF342342), Color(0xFF1B1525), Color(0xFF100D16)],
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: const Color(0x805B4672)),
              boxShadow: const [
                BoxShadow(color: Color(0x332A183C), blurRadius: 26, offset: Offset(0, 11)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.emoji_events_rounded, color: EotTheme.purple, size: 21),
                    SizedBox(width: 9),
                    Text('EOT ACHIEVEMENTS', style: TextStyle(color: EotTheme.purple, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 15),
                const Text('Your progress deserves the spotlight.',
                  style: TextStyle(fontSize: 23, height: 1.15, letterSpacing: -.55, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text(
                  'See the community’s weekly leaders and, once your EOT account is securely connected, your own points, badges and milestones.',
                  style: TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.55),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const _SectionTitle(eyebrow: 'COMMUNITY', title: 'Weekly leaderboard'),
          const SizedBox(height: 12),
          _LeaderboardPanel(
            data: leaderboard,
            entries: entries,
            isWinnersView: winners.isNotEmpty,
          ),
          const SizedBox(height: 25),
          const _SectionTitle(eyebrow: 'YOUR PERSONAL JOURNEY', title: 'Achievements and milestones'),
          const SizedBox(height: 12),
          _PersonalAchievementsGate(points: accountPoints, signedIn: accountSignedIn),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: const TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(fontSize: 19, letterSpacing: -.3, fontWeight: FontWeight.w900)),
        ],
      );
}

class _LeaderboardPanel extends StatelessWidget {
  const _LeaderboardPanel({
    required this.data,
    required this.entries,
    required this.isWinnersView,
  });

  final EotWeeklyLeaderboard? data;
  final List<EotWeeklyEntry> entries;
  final bool isWinnersView;

  @override
  Widget build(BuildContext context) {
    final emptyCopy = data == null
        ? 'The weekly community ranking will appear here when the EOT service publishes it.'
        : 'No public leaderboard entries have been published for this week yet.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EotTheme.panel,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: EotTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: EotTheme.purple, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isWinnersView ? 'Weekly winners' : 'Live weekly ranking',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              if (data != null)
                Text(data!.weekStart, style: const TextStyle(color: EotTheme.muted, fontSize: 9, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(emptyCopy, style: const TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.5)),
            )
          else
            for (final entry in entries.take(20))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: entry.rank == 1 ? EotTheme.purple.withValues(alpha: .20) : EotTheme.raised,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: entry.rank == 1 ? EotTheme.purple.withValues(alpha: .45) : EotTheme.border),
                      ),
                      child: Text(
                        '${entry.rank}',
                        style: const TextStyle(color: EotTheme.purple, fontWeight: FontWeight.w900, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(entry.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    Text('${entry.points} pts', style: const TextStyle(color: EotTheme.muted, fontSize: 10, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
          if (data?.updatedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Last updated ${_formatDate(data!.updatedAt!)}', style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
            ),
        ],
      ),
    );
  }
}

class _PersonalAchievementsGate extends StatelessWidget {
  const _PersonalAchievementsGate({required this.points, required this.signedIn});

  final Map<String, dynamic>? points;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final linked = points?['linked'] == true;
    final total = _asInt(points?['totalPoints']);
    final weekly = _asInt(points?['weeklyPoints']);
    final title = !signedIn
        ? 'Sign in to view your EOT progress'
        : points == null
            ? 'Connecting your EOT progress'
            : linked
                ? 'Your EOT points'
                : 'Your EOT participant link is pending';
    final body = !signedIn
        ? 'Sign in with the EOT account you already use. Your personal account points will only be shown after EOT verifies your session.'
        : points == null
            ? 'Your account is signed in. Your points and achievement records are being retrieved from the shared EOT database.'
            : linked
                ? 'Your point totals are linked to your existing EOT participant record. Your public sharing preferences remain controlled by your EOT profile settings.'
                : 'Your account is securely connected, but EOT has not linked it to an existing participant record yet. No points have been invented or assigned.';
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: EotTheme.panel,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: EotTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                linked ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                color: EotTheme.purple,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              if (linked)
                const _FeatureTag('CONNECTED'),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            body,
            style: const TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.55),
          ),
          if (linked) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _PointsMetric(
                    label: 'TOTAL POINTS',
                    value: total.toString(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PointsMetric(
                    label: 'THIS WEEK',
                    value: weekly.toString(),
                  ),
                ),
              ],
            ),
            if (points?['weekStart'] is String) ...[
              const SizedBox(height: 9),
              Text(
                'Week beginning ${points!['weekStart']}',
                style: const TextStyle(color: EotTheme.muted, fontSize: 9),
              ),
            ],
          ],
          const SizedBox(height: 13),
          const Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _FeatureTag('Points'),
              _FeatureTag('Badges'),
              _FeatureTag('Weekly wins'),
              _FeatureTag('Streaks'),
              _FeatureTag('Profile themes'),
            ],
          ),
        ],
      ),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _PointsMetric extends StatelessWidget {
  const _PointsMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: EotTheme.raised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: EotTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: EotTheme.muted, fontSize: 8, letterSpacing: 1.1, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(color: EotTheme.silver, fontSize: 23, fontWeight: FontWeight.w900)),
          ],
        ),
      );
}

class _FeatureTag extends StatelessWidget {
  const _FeatureTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: EotTheme.raised,
          border: Border.all(color: EotTheme.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: const TextStyle(color: EotTheme.silver, fontSize: 9, fontWeight: FontWeight.w700)),
      );
}

String _formatDate(DateTime date) =>
    '${date.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][date.month - 1]} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
