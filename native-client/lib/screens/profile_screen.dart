import 'package:flutter/material.dart';

import '../ui/theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('profile-list'),
    padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
    children: [
      const Text('YOUR EOT SPACE', style: TextStyle(color: EotTheme.purple, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
      const SizedBox(height: 7),
      const Text('Profile', style: TextStyle(fontSize: 29, letterSpacing: -1, fontWeight: FontWeight.w800)),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF281B37), Color(0xFF120F18)]),
          border: Border.all(color: EotTheme.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.account_circle_outlined, color: EotTheme.purple, size: 38),
          SizedBox(height: 12),
          Text('Your EOT account', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          SizedBox(height: 7),
          Text('Secure sign-in and personal profile sync are being prepared for the standalone apps.', style: TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.5)),
          SizedBox(height: 10),
          _StatusLine(label: 'Events and artists', status: 'Live from EOT cloud', ready: true),
          _StatusLine(label: 'Account and personal points', status: 'Secure sign-in API required', ready: false),
          _StatusLine(label: 'Saved events', status: 'Stored on this device for now', ready: false),
        ]),
      ),
      const SizedBox(height: 16),
      const _ProfileInfoCard(
        icon: Icons.emoji_events_outlined,
        title: 'Achievements',
        body: 'Weekly public leaderboard data can be read from EOT. Personal points and private achievements will only be shown after secure account authentication is connected.',
      ),
      const SizedBox(height: 10),
      const _ProfileInfoCard(
        icon: Icons.privacy_tip_outlined,
        title: 'Privacy first',
        body: 'This preparation app does not ask for an account ID or contain an EOT admin key. Personal data must be returned by a verified account session.',
      ),
      const SizedBox(height: 10),
      const _ProfileInfoCard(
        icon: Icons.devices_outlined,
        title: 'Native app',
        body: 'This interface is built with Flutter widgets, not a website embedded in a browser view.',
      ),
    ],
  );
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.label, required this.status, required this.ready});
  final String label, status;
  final bool ready;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: Row(children: [
      Icon(ready ? Icons.check_circle_rounded : Icons.pending_outlined, size: 15, color: ready ? EotTheme.purple : EotTheme.muted),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: const TextStyle(color: EotTheme.silver, fontSize: 11))),
      Text(status, style: TextStyle(color: ready ? EotTheme.purple : EotTheme.muted, fontSize: 10)),
    ]),
  );
}

class _ProfileInfoCard extends StatelessWidget {
  const _ProfileInfoCard({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: EotTheme.panel, border: Border.all(color: EotTheme.border), borderRadius: BorderRadius.circular(16)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 21, color: EotTheme.purple),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(body, style: const TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.5)),
      ])),
    ]),
  );
}
