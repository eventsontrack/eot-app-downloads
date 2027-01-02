import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.leaderboard});

  final EotWeeklyLeaderboard? leaderboard;

  @override
  Widget build(BuildContext context) {
    final winners = leaderboard?.winners ?? const <EotWeeklyEntry>[];
    final entries = winners.isNotEmpty
        ? winners
        : (leaderboard?.leaderboard ?? const <EotWeeklyEntry>[]);
    final hasPublishedData = leaderboard != null && entries.isNotEmpty;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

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
            reduceMotion: reduceMotion,
          ),
          const SizedBox(height: 25),
          const _SectionTitle(eyebrow: 'YOUR PERSONAL JOURNEY', title: 'Achievements and milestones'),
          const SizedBox(height: 12),
          const _PersonalAchievementsGate(),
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
    required this.reduceMotion,
  });

  final EotWeeklyLeaderboard? data;
  final List<EotWeeklyEntry> entries;
  final bool isWinnersView;
  final bool reduceMotion;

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
  const _PersonalAchievementsGate();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: EotTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: EotTheme.purple, size: 20),
                SizedBox(width: 9),
                Expanded(child: Text('Personal achievements are not connected yet', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 9),
            const Text(
              'Your points, earned badges, weekly wins, streaks and customizable achievement card will appear here after secure sign-in is connected to your existing EOT account. Nothing is guessed or stored against an unverified account.',
              style: TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.55),
            ),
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
