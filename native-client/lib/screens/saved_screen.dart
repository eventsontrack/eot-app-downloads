import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/event_card.dart';
import '../widgets/content_frame.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({
    super.key,
    required this.ids,
    required this.currentEvents,
    required this.snapshots,
    required this.onToggleSaved,
  });
  final Set<String> ids;
  final List<EotEvent> currentEvents;
  final Map<String, EotEvent> snapshots;
  final Future<void> Function(EotEvent) onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final current = {for (final e in currentEvents) e.id: e};
    final events = ids.map((id) => current[id] ?? snapshots[id]).whereType<EotEvent>().toList()
      ..sort((a, b) => (a.eventDate ?? DateTime(9999)).compareTo(b.eventDate ?? DateTime(9999)));
    return EotContentFrame(child: ListView(
      key: const PageStorageKey('saved-list'),
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
      children: [
        const Text('YOUR COLLECTION', style: TextStyle(color: EotTheme.purple, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Saved events', style: TextStyle(fontSize: 29, letterSpacing: -1, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Saved on this device. Cloud account sync will be enabled after secure EOT sign-in is available.', style: TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.45)),
        const SizedBox(height: 20),
        if (events.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: EotTheme.panel, border: Border.all(color: EotTheme.border), borderRadius: BorderRadius.circular(18)),
            child: const Column(children: [
              Icon(Icons.bookmark_border_rounded, size: 34, color: EotTheme.purple),
              SizedBox(height: 10),
              Text('Your saved events will appear here.', style: TextStyle(color: EotTheme.muted, fontSize: 12)),
            ]),
          )
        else
          for (final event in events)
            EotEventCard(
              key: ValueKey(event.id),
              event: event,
              isSaved: true,
              archivedSnapshot: !current.containsKey(event.id),
              onToggleSaved: () => onToggleSaved(event),
            ),
      ],
    ));
  }
}
