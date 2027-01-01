import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.leaderboard});
  final EotWeeklyLeaderboard? leaderboard;

  @override
  Widget build(BuildContext context) => EotContentFrame(child: ListView(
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
          _StatusLine(label: 'Public weekly leaderboard', status: 'Live from EOT cloud', ready: true),
          _StatusLine(label: 'Personal profile and points', status: 'Secure sign-in API required', ready: false),
          _StatusLine(label: 'Saved events', status: 'Stored on this device for now', ready: false),
        ]),
      ),
      const SizedBox(height: 16),
      _WeeklyLeaderboardCard(data: leaderboard),
      const SizedBox(height: 10),
      const _ProfileInfoCard(
        icon: Icons.emoji_events_outlined,
        title: 'Personal achievements',
        body: 'Your private points, earned badges and personal achievement settings will appear after secure EOT account authentication is connected. Public weekly results above already come from the live EOT service.',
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
  ));
}

class _WeeklyLeaderboardCard extends StatelessWidget {
  const _WeeklyLeaderboardCard({required this.data});
  final EotWeeklyLeaderboard? data;

  @override
  Widget build(BuildContext context) {
    final rows = data?.leaderboard ?? const <EotWeeklyEntry>[];
    final winners = data?.winners ?? const <EotWeeklyEntry>[];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EotTheme.panel,
        border: Border.all(color: EotTheme.border),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.emoji_events_outlined, color: EotTheme.purple, size: 20),
          const SizedBox(width: 8),
          const Expanded(child: Text('Weekly EOT leaderboard', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
          if (data != null) Text(data!.weekStart, style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
        ]),
        const SizedBox(height: 10),
        if (rows.isEmpty && winners.isEmpty)
          const Text('No public leaderboard entries for this week yet.', style: TextStyle(color: EotTheme.muted, fontSize: 11))
        else ...[
          for (final row in (winners.isNotEmpty ? winners : rows).take(10))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Container(
                  width: 25, height: 25, alignment: Alignment.center,
                  decoration: BoxDecoration(color: row.rank == 1 ? EotTheme.purple.withValues(alpha: .20) : EotTheme.raised, borderRadius: BorderRadius.circular(8)),
                  child: Text('${row.rank}', style: const TextStyle(color: EotTheme.purple, fontWeight: FontWeight.w900, fontSize: 10)),
                ),
                const SizedBox(width: 9),
                Expanded(child: Text(row.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                Text('${row.points} pts', style: const TextStyle(fontSize: 10, color: EotTheme.muted, fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
        if (data?.updatedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text('Updated ${_dateTime(data!.updatedAt!)}', style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
          ),
      ]),
    );
  }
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

String _dateTime(DateTime date) => '${date.day} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month - 1]} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
