import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.leaderboard});
  final EotWeeklyLeaderboard? leaderboard;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return EotContentFrame(
      child: ListView(
        key: const PageStorageKey('profile-list'),
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 34),
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: child,
              ),
            ),
            child: const _ProfileHero(),
          ),
          const SizedBox(height: 23),
          const _SectionHeading(eyebrow: 'YOUR EOT DATA', title: 'What is connected'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 590
                  ? (constraints.maxWidth - 10) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.event_available_rounded,
                      title: 'Events, artists and tours',
                      detail: 'Live from the shared EOT cloud. New event details and tour stops refresh automatically.',
                      status: 'Live from EOT cloud',
                      ready: true,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.emoji_events_rounded,
                      title: 'Public weekly leaderboard',
                      detail: 'Published weekly rankings and winners are fetched from the EOT service.',
                      status: 'Live from EOT cloud',
                      ready: true,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.account_circle_rounded,
                      title: 'Personal profile and points',
                      detail: 'Requires verified sign-in to your existing EOT account. The app does not guess an account ID.',
                      status: 'Secure sign-in not connected',
                      ready: false,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.bookmark_rounded,
                      title: 'Saved events and artist follows',
                      detail: 'These currently stay on this device. Cloud account sync will use the verified account session.',
                      status: 'Stored on this device',
                      ready: false,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const _SectionHeading(eyebrow: 'COMMUNITY', title: 'Weekly leaderboard'),
          const SizedBox(height: 12),
          _WeeklyLeaderboardCard(data: leaderboard),
          const SizedBox(height: 24),
          const _SectionHeading(eyebrow: 'COMING WITH ACCOUNT SYNC', title: 'Your achievements'),
          const SizedBox(height: 12),
          const _AchievementPreviewCard(),
          const SizedBox(height: 12),
          const _PrivacyCard(),
          const SizedBox(height: 12),
          const _NativeExperienceCard(),
        ],
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF30203F), Color(0xFF17111F), Color(0xFF100D16)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF59416F)),
          boxShadow: const [
            BoxShadow(color: Color(0x332A183C), blurRadius: 28, offset: Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0x332A1D3B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x777D5AA4)),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: EotTheme.purple, size: 25),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR EOT SPACE', style: TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('Profile', style: TextStyle(fontSize: 25, letterSpacing: -.7, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                const _StatusPill(label: 'ACCOUNT SYNC PENDING'),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Your EOT experience, connected.',
              style: TextStyle(fontSize: 20, height: 1.16, fontWeight: FontWeight.w800, letterSpacing: -.35),
            ),
            const SizedBox(height: 8),
            const Text(
              'The shared event catalogue and public leaderboard are live. Personal account features will be enabled only after secure sign-in is connected to your existing EOT account.',
              style: TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.55),
            ),
          ],
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0x332A1D3B),
          border: Border.all(color: const Color(0x777D5AA4)),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: const TextStyle(color: EotTheme.purple, fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w900),
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title});
  final String eyebrow, title;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: const TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(fontSize: 20, letterSpacing: -.5, fontWeight: FontWeight.w800)),
        ],
      );
}

class _CapabilityCard extends StatelessWidget {
  const _CapabilityCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.status,
    required this.ready,
  });

  final IconData icon;
  final String title, detail, status;
  final bool ready;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 148),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: EotTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: EotTheme.purple, size: 20),
                const Spacer(),
                Icon(
                  ready ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                  color: ready ? EotTheme.purple : EotTheme.muted,
                  size: 15,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(detail, style: const TextStyle(color: EotTheme.muted, fontSize: 10, height: 1.45)),
            const SizedBox(height: 11),
            Text(
              status,
              style: TextStyle(
                color: ready ? EotTheme.purple : EotTheme.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _WeeklyLeaderboardCard extends StatelessWidget {
  const _WeeklyLeaderboardCard({required this.data});
  final EotWeeklyLeaderboard? data;

  @override
  Widget build(BuildContext context) {
    final rows = data?.leaderboard ?? const <EotWeeklyEntry>[];
    final winners = data?.winners ?? const <EotWeeklyEntry>[];
    final displayed = winners.isNotEmpty ? winners : rows;
    final isEmpty = displayed.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EotTheme.panel,
        border: Border.all(color: EotTheme.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_outlined, color: EotTheme.purple, size: 20),
              const SizedBox(width: 8),
              const Expanded(child: Text('Weekly EOT leaderboard', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              if (data != null)
                Text(data!.weekStart, style: const TextStyle(color: EotTheme.muted, fontSize: 9, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 11),
          AnimatedSwitcher(
            duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: isEmpty
                ? const Padding(
                    key: ValueKey('leaderboard-empty'),
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No public leaderboard entries for this week yet.', style: TextStyle(color: EotTheme.muted, fontSize: 11)),
                  )
                : Column(
                    key: ValueKey('${data?.weekStart}-${displayed.length}-${displayed.first.points}'),
                    children: [
                      for (final row in displayed.take(10))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: row.rank == 1 ? EotTheme.purple.withValues(alpha: .20) : EotTheme.raised,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text('${row.rank}', style: const TextStyle(color: EotTheme.purple, fontWeight: FontWeight.w900, fontSize: 10)),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  row.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text('${row.points} pts', style: const TextStyle(fontSize: 10, color: EotTheme.muted, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          if (data?.updatedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Updated ${_dateTime(data!.updatedAt!)}', style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
            ),
        ],
      ),
    );
  }
}

class _AchievementPreviewCard extends StatelessWidget {
  const _AchievementPreviewCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF21182D), Color(0xFF14101B)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: EotTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: EotTheme.purple, size: 20),
                SizedBox(width: 8),
                Expanded(child: Text('Your customizable achievement card', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Personal points, earned badges, weekly wins, streaks and profile themes are part of the EOT account experience. They will appear here after verified account sync is available.',
              style: TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.5),
            ),
            const SizedBox(height: 14),
            const Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _FeatureTag(label: 'Points'),
                _FeatureTag(label: 'Badges'),
                _FeatureTag(label: 'Weekly wins'),
                _FeatureTag(label: 'Streaks'),
                _FeatureTag(label: 'Profile themes'),
              ],
            ),
          ],
        ),
      );
}

class _FeatureTag extends StatelessWidget {
  const _FeatureTag({required this.label});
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

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) => const _InfoCard(
        icon: Icons.shield_outlined,
        title: 'Privacy and account safety',
        body: 'No admin secret is stored in the app. Personal profile and points will only be read or changed through a verified EOT account session.',
      );
}

class _NativeExperienceCard extends StatelessWidget {
  const _NativeExperienceCard();

  @override
  Widget build(BuildContext context) => const _InfoCard(
        icon: Icons.devices_rounded,
        title: 'Standalone native interface',
        body: 'Navigation, cards, menus and actions are rendered by Flutter. The app does not embed the EOT website inside a WebView.',
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          border: Border.all(color: EotTheme.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 21, color: EotTheme.purple),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(body, style: const TextStyle(color: EotTheme.muted, fontSize: 10, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      );
}

String _dateTime(DateTime date) =>
    '${date.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][date.month - 1]} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
