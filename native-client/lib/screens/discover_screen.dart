import 'package:flutter/material.dart';

import '../data/models.dart';
import '../ui/theme.dart';
import '../widgets/event_card.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    required this.events,
    required this.artists,
    required this.cities,
    required this.savedIds,
    required this.onToggleSaved,
    required this.onRefresh,
    required this.loading,
    required this.error,
  });
  final List<EotEvent> events;
  final List<EotArtist> artists;
  final List<String> cities;
  final Set<String> savedIds;
  final Future<void> Function(EotEvent) onToggleSaved;
  final Future<void> Function() onRefresh;
  final bool loading;
  final String? error;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();
  String _category = 'All';
  String _city = 'All cities';

  static const _categories = ['All', 'Concerts', 'Festivals', 'DJ Nights', 'Sports', 'Experiences'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<EotEvent> get _visibleEvents {
    final q = _search.text.trim().toLowerCase();
    return widget.events.where((event) {
      final category = event.category.toLowerCase();
      final matchesCategory = _category == 'All' ||
          (_category == 'Concerts' && category.contains('concert')) ||
          (_category == 'Festivals' && category.contains('festival')) ||
          (_category == 'DJ Nights' && (category.contains('dj') || category.contains('club'))) ||
          (_category == 'Sports' && (category.contains('sport') || category.contains('cricket') || category.contains('football'))) ||
          (_category == 'Experiences' && !(category.contains('concert') || category.contains('festival') || category.contains('dj') || category.contains('club') || category.contains('sport')));
      final matchesCity = _city == 'All cities' || event.city.toLowerCase() == _city.toLowerCase();
      final haystack = [
        event.title, event.city, event.venue, event.category, event.organizer, ...event.artists,
      ].join(' ').toLowerCase();
      return matchesCategory && matchesCity && (q.isEmpty || haystack.contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final events = _visibleEvents;
    final tours = groupTours(widget.events);
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: EotTheme.purple,
      backgroundColor: EotTheme.panel,
      child: ListView(
        key: const PageStorageKey('discover-list'),
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 32),
        children: [
          const _Eyebrow('YOUR INDIA EVENT RADAR'),
          const SizedBox(height: 17),
          const _HeroTitle(),
          const SizedBox(height: 12),
          const Text('Concerts, festivals, DJ nights and experiences worth showing up for.',
              style: TextStyle(color: EotTheme.muted, fontSize: 15, height: 1.55)),
          const SizedBox(height: 25),
          LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth > 560;
            final search = TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search artist, event or city',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            );
            final city = DropdownButtonFormField<String>(
              initialValue: _city,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on_outlined)),
              dropdownColor: EotTheme.raised,
              items: ['All cities', ...widget.cities.toSet().toList()..sort()]
                  .map((name) => DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (value) => setState(() => _city = value ?? 'All cities'),
            );
            if (wide) {
              return Row(children: [
                Expanded(flex: 3, child: search),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: city),
              ]);
            }
            return Column(children: [search, const SizedBox(height: 10), city]);
          }),
          const SizedBox(height: 13),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final category in _categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                    showCheckmark: false,
                    selectedColor: EotTheme.purple,
                    backgroundColor: EotTheme.panel,
                    side: BorderSide(color: _category == category ? EotTheme.purple : EotTheme.border),
                    labelStyle: TextStyle(
                      color: _category == category ? EotTheme.ink : EotTheme.silver,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ]),
          ),
          if (widget.error != null && widget.events.isNotEmpty) ...[
            const SizedBox(height: 13),
            _SyncWarning(message: 'Showing the last loaded event list. ${widget.error!}'),
          ],
          if (widget.error != null && widget.events.isEmpty && !widget.loading) ...[
            const SizedBox(height: 18),
            _RetryPanel(message: widget.error!, onRetry: widget.onRefresh),
          ],
          if (widget.loading && widget.events.isEmpty) ...[
            const SizedBox(height: 26),
            const Center(child: CircularProgressIndicator(color: EotTheme.purple)),
          ],
          if (widget.artists.isNotEmpty) ...[
            const SizedBox(height: 26),
            const _SectionHeading(eyebrow: 'MEET THE MUSIC', title: 'Artists to follow'),
            const SizedBox(height: 12),
            SizedBox(
              height: 135,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.artists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _ArtistMiniCard(artist: widget.artists[index]),
              ),
            ),
          ],
          if (tours.isNotEmpty) ...[
            const SizedBox(height: 27),
            const _SectionHeading(eyebrow: 'ON THE ROAD', title: 'Multi-city tours'),
            const SizedBox(height: 12),
            for (final tour in tours) _TourCard(tour: tour),
          ],
          const SizedBox(height: 29),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Expanded(child: _SectionHeading(eyebrow: 'ON THE RADAR', title: 'Upcoming events')),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(border: Border.all(color: EotTheme.border), borderRadius: BorderRadius.circular(30)),
              child: Text('${events.length} FOUND', style: const TextStyle(color: EotTheme.muted, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 15),
          if (events.isEmpty && widget.error == null && !widget.loading)
            const _EmptyPanel(message: 'No events match these filters yet. Try another city or category.')
          else
            for (final event in events)
              EotEventCard(
                key: ValueKey(event.id),
                event: event,
                isSaved: widget.savedIds.contains(event.id),
                onToggleSaved: () => widget.onToggleSaved(event),
              ),
          if (widget.loading && widget.events.isNotEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: EotTheme.purple)))),
        ],
      ),
    );
  }
}

class _HeroTitle extends StatelessWidget {
  const _HeroTitle();
  @override
  Widget build(BuildContext context) => RichText(
    text: const TextSpan(
      style: TextStyle(fontSize: 38, height: 1.06, letterSpacing: -1.7, fontWeight: FontWeight.w800, color: EotTheme.silver),
      children: [
        TextSpan(text: 'Find your next '),
        TextSpan(text: 'live\nmoment.', style: TextStyle(color: EotTheme.purple, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600, fontFamily: 'serif')),
      ],
    ),
  );
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 7, height: 7, decoration: const BoxDecoration(color: EotTheme.purple, shape: BoxShape.circle)),
    const SizedBox(width: 9),
    Text(text, style: const TextStyle(color: EotTheme.purple, fontSize: 10, letterSpacing: 2.0, fontWeight: FontWeight.w800)),
  ]);
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title});
  final String eyebrow, title;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(eyebrow, style: const TextStyle(color: EotTheme.muted, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
    const SizedBox(height: 6),
    Text(title, style: const TextStyle(fontSize: 23, letterSpacing: -.8, fontWeight: FontWeight.w800)),
  ]);
}

class _ArtistMiniCard extends StatelessWidget {
  const _ArtistMiniCard({required this.artist});
  final EotArtist artist;
  @override
  Widget build(BuildContext context) => Container(
    width: 106,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: EotTheme.panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: EotTheme.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipOval(
        child: SizedBox(width: 51, height: 51, child: artist.photoUrl.isEmpty
          ? Container(color: EotTheme.raised, alignment: Alignment.center, child: const Icon(Icons.mic_none_rounded, color: EotTheme.purple))
          : Image.network(artist.photoUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: EotTheme.raised, alignment: Alignment.center, child: const Icon(Icons.mic_none_rounded, color: EotTheme.purple)))),
      ),
      const Spacer(),
      Text(artist.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
      Text(artist.genre.isEmpty ? (artist.verified ? 'Verified by EOT' : 'Artist') : artist.genre,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: EotTheme.muted, fontSize: 9)),
    ]),
  );
}

class _TourCard extends StatelessWidget {
  const _TourCard({required this.tour});
  final EotTour tour;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: EotTheme.panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: EotTheme.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.route_rounded, color: EotTheme.purple, size: 17),
        const SizedBox(width: 8),
        Expanded(child: Text(tour.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
        Text('${tour.stops.length} STOPS', style: const TextStyle(fontSize: 9, color: EotTheme.muted, letterSpacing: 1)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final stop in tour.stops)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(color: EotTheme.raised, borderRadius: BorderRadius.circular(20)),
            child: Text('${stop.city.isEmpty ? 'City TBA' : stop.city} · ${_shortDate(stop.eventDate)}', style: const TextStyle(color: EotTheme.silver, fontSize: 10)),
          ),
      ]),
    ]),
  );
}

class _SyncWarning extends StatelessWidget {
  const _SyncWarning({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: EotTheme.raised, borderRadius: BorderRadius.circular(12), border: Border.all(color: EotTheme.border)),
    child: Text(message, style: const TextStyle(color: EotTheme.muted, fontSize: 11)),
  );
}

class _RetryPanel extends StatelessWidget {
  const _RetryPanel({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: EotTheme.panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: EotTheme.border)),
    child: Column(children: [
      const Icon(Icons.cloud_off_rounded, size: 29, color: EotTheme.purple),
      const SizedBox(height: 9),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: EotTheme.muted, fontSize: 11)),
      const SizedBox(height: 12),
      FilledButton.tonal(onPressed: onRetry, child: const Text('Try again')),
    ]),
  );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: EotTheme.panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: EotTheme.border)),
    child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: EotTheme.muted, fontSize: 12)),
  );
}

String _shortDate(DateTime? date) => date == null ? 'Date TBA' : '${date.day} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month - 1]}';
