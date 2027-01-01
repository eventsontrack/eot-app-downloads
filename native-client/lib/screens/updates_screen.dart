import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key, required this.announcements, required this.onRefresh});
  final List<EotAnnouncement> announcements;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    color: EotTheme.purple,
    backgroundColor: EotTheme.panel,
    child: ListView(
      key: const PageStorageKey('updates-list'),
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
      children: [
        const Text('THE LATEST', style: TextStyle(color: EotTheme.purple, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Updates', style: TextStyle(fontSize: 29, letterSpacing: -1, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Announcements and important updates from Events On Track.', style: TextStyle(color: EotTheme.muted, fontSize: 12)),
        const SizedBox(height: 20),
        if (announcements.isEmpty)
          Container(
            padding: const EdgeInsets.all(23),
            decoration: BoxDecoration(color: EotTheme.panel, border: Border.all(color: EotTheme.border), borderRadius: BorderRadius.circular(17)),
            child: const Column(children: [
              Icon(Icons.notifications_none_rounded, size: 32, color: EotTheme.purple),
              SizedBox(height: 10),
              Text('No new announcements right now.', style: TextStyle(color: EotTheme.muted, fontSize: 12)),
            ]),
          )
        else
          for (final announcement in announcements)
            Container(
              margin: const EdgeInsets.only(bottom: 11),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: EotTheme.panel,
                border: Border.all(color: EotTheme.border),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: EotTheme.purple, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(announcement.kind.toUpperCase(), style: const TextStyle(color: EotTheme.purple, fontWeight: FontWeight.w800, fontSize: 9, letterSpacing: 1.2)),
                  const Spacer(),
                  if (announcement.createdAt != null)
                    Text(_date(announcement.createdAt!), style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
                ]),
                const SizedBox(height: 10),
                Text(announcement.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(announcement.message, style: const TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.5)),
              ]),
            ),
      ],
    ),
  );
}

String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month - 1]} ${date.year}';
