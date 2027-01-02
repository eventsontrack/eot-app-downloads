import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import '../ui/motion.dart';
import '../ui/theme.dart';

class EotEventCard extends StatelessWidget {
  const EotEventCard({
    super.key,
    required this.event,
    required this.isSaved,
    required this.onToggleSaved,
    this.archivedSnapshot = false,
    this.isArchivedRecord = false,
  });

  final EotEvent event;
  final bool isSaved;
  final bool archivedSnapshot;
  final bool isArchivedRecord;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final date = _dateRange(event.eventDate, event.endDate);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return EotReveal(
      key: ValueKey('eot-event-reveal-${event.id}'),
      child: EotInteractiveScale(
      child: Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: EotTheme.panel,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: EotTheme.border, width: .85),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF20172B), Color(0xFF110E17)],
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => EotEventDetailSheet(
            event: event,
            isSaved: isSaved,
            onToggleSaved: onToggleSaved,
            isArchivedRecord: isArchivedRecord,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 104,
                  height: 132,
                  child: event.posterUrl.isEmpty
                      ? const _PosterFallback()
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            const _PosterFallback(),
                            Image.network(
                              event.posterUrl,
                              fit: BoxFit.cover,
                              frameBuilder: (context, child, frame, syncLoaded) {
                                final reduceMotion = MediaQuery.of(context).disableAnimations;
                                return AnimatedOpacity(
                                  opacity: syncLoaded || frame != null ? 1 : 0,
                                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
                                  child: child,
                                );
                              },
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(event.category.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.35, fontWeight: FontWeight.w800))),
                      if (event.featured) _MiniBadge(label: 'EOT PICK'),
                    ]),
                    const SizedBox(height: 7),
                    Text(event.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, height: 1.17, color: EotTheme.silver, fontWeight: FontWeight.w800)),
                    if (event.artists.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(event.artists.join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFD3C5E3), fontSize: 11, height: 1.3)),
                    ],
                    const SizedBox(height: 8),
                    _InfoLine(icon: Icons.calendar_month_outlined, text: date.isEmpty ? 'Date to be announced' : date),
                    if (event.startTime.isNotEmpty) _InfoLine(icon: Icons.schedule_rounded, text: event.startTime),
                    if (event.city.isNotEmpty) _InfoLine(icon: Icons.location_on_outlined, text: [event.city, event.venue].where((v) => v.isNotEmpty).join(' · ')),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: Text(isArchivedRecord ? 'PAST EVENT · ARCHIVED' : archivedSnapshot ? 'Not in upcoming feed' : (event.ticketPartner.isNotEmpty ? event.ticketPartner : 'Explore event'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: isArchivedRecord || archivedSnapshot ? EotTheme.muted : const Color(0xFFC7B2E3), fontSize: 10, fontWeight: FontWeight.w600))),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: isSaved ? 'Remove from Saved' : 'Save event',
                        onPressed: onToggleSaved,
                        icon: _animatedSaveIcon(isSaved, reduceMotion),
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      )));
  }
}

class EotEventDetailSheet extends StatefulWidget {
  const EotEventDetailSheet({
    super.key,
    required this.event,
    required this.isSaved,
    required this.onToggleSaved,
    this.isArchivedRecord = false,
  });

  final EotEvent event;
  final bool isSaved;
  final bool isArchivedRecord;
  final VoidCallback onToggleSaved;

  @override
  State<EotEventDetailSheet> createState() => _EotEventDetailSheetState();
}

class _EotEventDetailSheetState extends State<EotEventDetailSheet> {
  late bool _isSaved;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.isSaved;
  }

  void _toggleSaved() {
    widget.onToggleSaved();
    setState(() => _isSaved = !_isSaved);
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .92),
      decoration: const BoxDecoration(
        color: EotTheme.panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: EotTheme.purpleDeep, width: 1)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 24 + bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: EotTheme.muted.withValues(alpha: .45), borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 17),
          if (event.posterUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 8,
                child: Image.network(event.posterUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _PosterFallback()),
              ),
            )
          else
            const SizedBox(height: 12),
          const SizedBox(height: 17),
          Text(event.category.toUpperCase(), style: const TextStyle(color: EotTheme.purple, fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 10)),
          const SizedBox(height: 7),
          Text(event.title, style: const TextStyle(fontSize: 25, height: 1.12, fontWeight: FontWeight.w800)),
          if (widget.isArchivedRecord) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: EotTheme.raised, borderRadius: BorderRadius.circular(20), border: Border.all(color: EotTheme.border)),
              child: const Text('ARCHIVED EVENT', style: TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
            ),
          ],
          if (event.artists.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Text(event.artists.join(' · '), style: const TextStyle(color: Color(0xFFD0B6FF), fontSize: 13))),
          const SizedBox(height: 15),
          _DetailRow(Icons.calendar_month_outlined, _dateRange(event.eventDate, event.endDate)),
          if (event.startTime.isNotEmpty) _DetailRow(Icons.schedule_rounded, event.startTime),
          if (event.venue.isNotEmpty) _DetailRow(Icons.location_on_outlined, [event.venue, event.city, event.state].where((v) => v.isNotEmpty).join(', ')),
          if (event.address.isNotEmpty) _DetailRow(Icons.map_outlined, event.address),
          if (event.organizer.isNotEmpty)
            _DetailRow(
              Icons.business_outlined,
              'Organiser: ${event.organizer}${event.organizerVerified ? ' · Verified by EOT' : ''}',
            ),
          if (event.ticketPartner.isNotEmpty)
            _DetailRow(
              Icons.confirmation_number_outlined,
              'Tickets: ${event.ticketPartner}${event.ticketPartnerVerified ? ' · Verified by EOT' : ''}',
            ),
          if (event.ageLimit.isNotEmpty) _DetailRow(Icons.verified_user_outlined, 'Age limit: ${event.ageLimit}'),
          if (event.verifiedArtists.isNotEmpty)
            _DetailRow(Icons.verified_rounded, 'Verified artists: ${event.verifiedArtists.join(', ')}'),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 13),
            const Text('ABOUT THIS EVENT', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: EotTheme.muted, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(event.description, style: const TextStyle(color: EotTheme.silver, fontSize: 13, height: 1.55)),
          ],
          const SizedBox(height: 19),
          Wrap(spacing: 9, runSpacing: 9, children: [
            OutlinedButton.icon(
              onPressed: _toggleSaved,
              icon: _animatedSaveIcon(_isSaved, reduceMotion),
              label: Text(_isSaved ? 'Saved' : 'Save event'),
            ),
            OutlinedButton.icon(
              onPressed: () => Share.share('${event.title}\n${event.city} · ${_dateRange(event.eventDate, event.endDate)}\n${event.ticketUrl.isNotEmpty ? event.ticketUrl : 'Events On Track'}'),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share'),
            ),
            if (event.ticketUrl.isNotEmpty)
              FilledButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(event.ticketUrl);
                  if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the ticket link.')));
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Tickets'),
              ),
          ]),
        ]),
      ),
    );
  }
}


Widget _animatedSaveIcon(bool isSaved, bool reduceMotion) => AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 190),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .72, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Icon(
        isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        key: ValueKey(isSaved),
        color: isSaved ? EotTheme.purple : EotTheme.muted,
      ),
    );

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF281B37),
    alignment: Alignment.center,
    child: const Icon(Icons.music_note_rounded, size: 43, color: EotTheme.purple),
  );
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(color: EotTheme.purple, borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: const TextStyle(color: EotTheme.ink, fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w900)),
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(children: [
      Icon(icon, size: 13, color: EotTheme.muted),
      const SizedBox(width: 6),
      Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: EotTheme.muted))),
    ]),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: EotTheme.purple, size: 17),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: EotTheme.silver, fontSize: 12, height: 1.4))),
    ]),
  );
}

String _dateRange(DateTime? start, DateTime? end) {
  if (start == null) return '';
  String fmt(DateTime d) => '${_month(d.month)} ${d.day}, ${d.year}';
  if (end == null || DateUtils.isSameDay(start, end)) return fmt(start);
  return '${fmt(start)} – ${fmt(end)}';
}
String _month(int m) => const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m - 1];
