import 'package:flutter/material.dart';

import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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

