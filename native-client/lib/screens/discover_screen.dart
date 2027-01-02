import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import '../ui/motion.dart';
import '../ui/theme.dart';
import '../widgets/event_card.dart';
import '../widgets/content_frame.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    required this.events,
    required this.artists,
    required this.banners,
    required this.onOpenArtist,
    required this.followedArtistIds,
    required this.onToggleArtistFollow,
    required this.cities,
    required this.savedIds,
    required this.onToggleSaved,
    required this.onRefresh,
    required this.onLoadArchived,
    required this.loading,
    required this.error,
  });
  final List<EotEvent> events;
  final List<EotArtist> artists;
  final List<EotBanner> banners;
  final Future<EotArtistDetail?> Function(EotArtist artist) onOpenArtist;
  final Set<String> followedArtistIds;
  final Future<void> Function(EotArtist artist) onToggleArtistFollow;
  final List<String> cities;
  final Set<String> savedIds;
  final Future<void> Function(EotEvent) onToggleSaved;
  final Future<void> Function() onRefresh;
  final Future<EotArchivedPage> Function(int offset) onLoadArchived;
  final bool loading;
  final String? error;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();
  final _bannerController = PageController(viewportFraction: .94);
  String _category = 'All';
  String _city = 'All cities';
  bool _showArchive = false;
  bool _archiveLoading = false;
  List<EotEvent> _archivedEvents = [];
  int _archiveTotal = 0;
  int? _nextArchiveOffset;
  String? _archiveError;
  bool _archiveFromCache = false;

  static const _categories = ['All', 'Concerts', 'Festivals', 'DJ Nights', 'Sports', 'Experiences'];

  @override
  void dispose() {
    _search.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  List<EotEvent> _filterEvents(List<EotEvent> source) {
    final q = _search.text.trim().toLowerCase();
    return source.where((event) {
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

  List<EotEvent> _eventsForArtist(EotArtist artist) {
    final name = artist.name.trim().toLowerCase();
    return widget.events.where((event) =>
      (event.artistId.isNotEmpty && event.artistId == artist.id) ||
      event.artists.any((value) => value.trim().toLowerCase() == name)
    ).toList();
  }

  List<EotEvent> get _visibleEvents => _filterEvents(widget.events);
  List<EotEvent> get _visibleArchivedEvents => _filterEvents(_archivedEvents);

  Future<void> _refreshCurrent() async {
    if (_showArchive) {
      await _loadArchived(reset: true);
    } else {
      await widget.onRefresh();
    }
  }

  Future<void> _loadArchived({bool reset = false}) async {
    if (_archiveLoading) return;
    if (!reset && _nextArchiveOffset == null && _archivedEvents.isNotEmpty) return;
    final offset = reset ? 0 : (_nextArchiveOffset ?? 0);
    setState(() {
      _archiveLoading = true;
      _archiveError = null;
    });
    try {
      final page = await widget.onLoadArchived(offset);
      if (!mounted) return;
      setState(() {
        final existing = reset ? <String>{} : _archivedEvents.map((e) => e.id).toSet();
        final additions = page.events.where((event) => !existing.contains(event.id));
        _archivedEvents = reset ? page.events : [..._archivedEvents, ...additions];
        _archiveTotal = page.total;
        _nextArchiveOffset = page.nextOffset;
        _archiveFromCache = page.isCached;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _archiveError = error.toString());
    } finally {
      if (mounted) setState(() => _archiveLoading = false);
    }
  }

  void _selectArchive(bool showArchive) {
    if (_showArchive == showArchive) return;
    setState(() => _showArchive = showArchive);
    if (showArchive && _archivedEvents.isEmpty) {
      _loadArchived(reset: true);
    }
  }

  void _showArtist(BuildContext context, EotArtist artist) {
    final future = widget.onOpenArtist(artist);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        var isFollowing = widget.followedArtistIds.contains(artist.id);
        return StatefulBuilder(
          builder: (context, setSheetState) => _ArtistDetailSheet(
            future: future,
            fallback: artist,
            savedIds: widget.savedIds,
            onToggleSaved: widget.onToggleSaved,
            isFollowing: isFollowing,
            onToggleFollow: () {
              setSheetState(() => isFollowing = !isFollowing);
              widget.onToggleArtistFollow(artist);
            },
          ),
        );
      },
    );
  }

  Future<void> _openBanner(EotBanner banner) async {
    if (banner.eventId.isNotEmpty) {
      final matches = widget.events.where((value) => value.id == banner.eventId).toList();
      final event = matches.isEmpty ? null : matches.first;
      if (event != null) {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => EotEventDetailSheet(
            event: event,
            isSaved: widget.savedIds.contains(event.id),
            onToggleSaved: () => widget.onToggleSaved(event),
          ),
        );
        return;
      }
    }
    final uri = Uri.tryParse(banner.linkUrl);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = _visibleEvents;
    final archivedEvents = _visibleArchivedEvents;
    final displayedEvents = _showArchive ? archivedEvents : events;
    final tours = groupTours(_showArchive ? _archivedEvents : widget.events);
    return RefreshIndicator(
      onRefresh: _refreshCurrent,
      color: EotTheme.purple,
      backgroundColor: EotTheme.panel,
      child: EotContentFrame(child: ListView(
        key: const PageStorageKey('discover-list'),
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 32),
        children: [
          const _Eyebrow('YOUR INDIA EVENT RADAR'),
          const SizedBox(height: 17),
          const _HeroTitle(),
          const SizedBox(height: 12),
          const Text('Concerts, festivals, DJ nights and experiences worth showing up for.',
              style: TextStyle(color: EotTheme.muted, fontSize: 15, height: 1.55)),
          if (!_showArchive && widget.banners.isNotEmpty) ...[
            const SizedBox(height: 21),
            SizedBox(
              height: 158,
              child: PageView.builder(
                itemCount: widget.banners.length,
                controller: _bannerController,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _PromoBannerCard(
                    banner: widget.banners[index],
                    onTap: () => _openBanner(widget.banners[index]),
                  ),
                ),
              ),
            ),
          ],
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
            final cityOptions = <String>{
              ...widget.cities,
              if (_showArchive) ..._archivedEvents.map((event) => event.city).where((value) => value.isNotEmpty),
            }.toList()..sort();
            final city = DropdownButtonFormField<String>(
              initialValue: _city,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on_outlined)),
              dropdownColor: EotTheme.raised,
              items: ['All cities', ...cityOptions]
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
          Row(children: [
            ChoiceChip(
              label: const Text('Upcoming'),
              selected: !_showArchive,
              showCheckmark: false,
              onSelected: (_) => _selectArchive(false),
              selectedColor: EotTheme.purple,
              backgroundColor: EotTheme.panel,
              side: BorderSide(color: !_showArchive ? EotTheme.purple : EotTheme.border),
              labelStyle: TextStyle(color: !_showArchive ? EotTheme.ink : EotTheme.silver, fontSize: 11, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Past events'),
              selected: _showArchive,
              showCheckmark: false,
              onSelected: (_) => _selectArchive(true),
              selectedColor: EotTheme.purple,
              backgroundColor: EotTheme.panel,
              side: BorderSide(color: _showArchive ? EotTheme.purple : EotTheme.border),
              labelStyle: TextStyle(color: _showArchive ? EotTheme.ink : EotTheme.silver, fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ]),
          const SizedBox(height: 9),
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
          if (!_showArchive && widget.artists.isNotEmpty) ...[
            const SizedBox(height: 26),
            const _SectionHeading(eyebrow: 'MEET THE MUSIC', title: 'Artists to follow'),
            const SizedBox(height: 12),
            SizedBox(
              height: 135,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.artists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _ArtistMiniCard(
                  artist: widget.artists[index],
                  isFollowing: widget.followedArtistIds.contains(widget.artists[index].id),
                  onTap: () => _showArtist(context, widget.artists[index]),
                ),
              ),
            ),
          ],
          if (!_showArchive) ...[
            for (final artist in widget.artists.where((artist) => widget.followedArtistIds.contains(artist.id)))
              if (_eventsForArtist(artist).isNotEmpty) ...[
                const SizedBox(height: 25),
                _SectionHeading(eyebrow: 'YOUR ARTIST RADAR', title: artist.name),
                const SizedBox(height: 10),
                for (final event in _eventsForArtist(artist))
                  EotEventCard(
                    key: ValueKey('followed-${artist.id}-${event.id}'),
                    event: event,
                    isSaved: widget.savedIds.contains(event.id),
                    onToggleSaved: () => widget.onToggleSaved(event),
                  ),
              ],
          ],
          if (tours.isNotEmpty) ...[
            const SizedBox(height: 27),
            _SectionHeading(
              eyebrow: _showArchive ? 'ROUTE HISTORY' : 'ON THE ROAD',
              title: _showArchive ? 'Completed tours' : 'Multi-city tours',
            ),
            const SizedBox(height: 12),
            for (final tour in tours) _TourCard(tour: tour, savedIds: widget.savedIds, onToggleSaved: widget.onToggleSaved),
          ],
          const SizedBox(height: 29),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: _SectionHeading(
              eyebrow: _showArchive ? 'FROM THE ARCHIVE' : 'ON THE RADAR',
              title: _showArchive ? 'Past events' : 'Upcoming events',
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(border: Border.all(color: EotTheme.border), borderRadius: BorderRadius.circular(30)),
              child: Text(
                _showArchive ? '$_archiveTotal ARCHIVED' : '${events.length} FOUND',
                style: const TextStyle(color: EotTheme.muted, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w800),
              ),
            ),
          ]),
          const SizedBox(height: 15),
          if (_showArchive && _archiveFromCache) ...[
            const SizedBox(height: 3),
            _SyncWarning(message: 'Showing the last saved archive snapshot. Reconnect to refresh the archive.'),
          ],
          if (_showArchive && _archiveError != null) ...[
            const SizedBox(height: 8),
            _RetryPanel(message: _archiveError!, onRetry: () => _loadArchived(reset: _archivedEvents.isEmpty)),
          ],
          if (_showArchive && _archiveLoading && archivedEvents.isEmpty) ...[
            const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: EotTheme.purple))),
          ] else if (_showArchive && _archivedEvents.isEmpty && archivedEvents.isEmpty && _archiveError == null) ...[
            const _EmptyPanel(message: 'No archived events are available yet. Past events will appear here after EOT archives them.'),
          ] else if (_showArchive && _archivedEvents.isNotEmpty && archivedEvents.isEmpty) ...[
            const _EmptyPanel(message: 'No past events match these filters. Try another city, category or search term.'),
          ] else if (!_showArchive && events.isEmpty && widget.error == null && !widget.loading) ...[
            const _EmptyPanel(message: 'No events match these filters yet. Try another city or category.'),
          ] else
            for (final event in displayedEvents)
              EotEventCard(
                key: ValueKey(event.id),
                event: event,
                isSaved: widget.savedIds.contains(event.id),
                isArchivedRecord: _showArchive,
                onToggleSaved: () => widget.onToggleSaved(event),
              ),
          if (_showArchive && _archiveLoading && archivedEvents.isNotEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: EotTheme.purple)))),
          if (_showArchive && !_archiveLoading && _nextArchiveOffset != null)
            Center(
              child: OutlinedButton.icon(
                onPressed: () => _loadArchived(),
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('Load more past events'),
              ),
            ),
          if (!_showArchive && widget.loading && widget.events.isNotEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: EotTheme.purple)))),
        ],
      )),
    );
  }
}

class _PromoBannerCard extends StatelessWidget {
  const _PromoBannerCard({required this.banner, required this.onTap});
  final EotBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => EotInteractiveScale(child: Material(
    color: EotTheme.panel,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (banner.imageUrl.isNotEmpty)
            Image.network(
              banner.imageUrl,
              fit: BoxFit.cover,
              frameBuilder: (context, child, frame, syncLoaded) {
                final reduceMotion = MediaQuery.of(context).disableAnimations;
                return AnimatedOpacity(
                  opacity: syncLoaded || frame != null ? 1 : 0,
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 320),
                  child: child,
                );
              },
              errorBuilder: (_, __, ___) => const _BannerFallback(),
              loadingBuilder: (context, child, progress) => progress == null ? child : const _BannerFallback(),
            )
          else
            const _BannerFallback(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x0008070D), Color(0xC908070D), Color(0xF208070D)],
                stops: [0, .52, 1],
              ),
            ),
          ),
          Positioned(
            left: 15,
            right: 15,
            bottom: 13,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('EVENTS ON TRACK', style: TextStyle(color: EotTheme.purple, fontSize: 8, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
                if (banner.title.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(banner.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: EotTheme.silver, fontSize: 16, fontWeight: FontWeight.w900)),
                ],
                if (banner.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(banner.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFD1C7DA), fontSize: 10)),
                ],
              ],
            ),
          ),
          if (banner.linkType != 'none' || banner.linkUrl.isNotEmpty || banner.eventId.isNotEmpty)
            const Positioned(
              top: 11,
              right: 11,
              child: Icon(Icons.arrow_outward_rounded, color: Colors.white, size: 17),
            ),
        ],
      ),
    ),
  ));
}

class _BannerFallback extends StatelessWidget {
  const _BannerFallback();
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3C2653), Color(0xFF110D19)]),
    ),
    alignment: Alignment.center,
    child: const Icon(Icons.confirmation_number_outlined, color: EotTheme.purple, size: 34),
  );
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
  const _ArtistMiniCard({required this.artist, required this.isFollowing, required this.onTap});
  final EotArtist artist;
  final bool isFollowing;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => EotInteractiveScale(child: Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
          Row(children: [
            Expanded(child: Text(artist.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11))),
            if (artist.verified) const Icon(Icons.verified_rounded, size: 12, color: EotTheme.purple),
          ]),
          Text(isFollowing ? 'FOLLOWING · ${artist.genre.isEmpty ? 'ARTIST' : artist.genre}' : (artist.genre.isEmpty ? (artist.verified ? 'Verified by EOT' : 'Artist') : artist.genre),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: isFollowing ? EotTheme.purple : EotTheme.muted, fontSize: 9, fontWeight: isFollowing ? FontWeight.w800 : FontWeight.w500)),
        ]),
      ),
    ),
  ));
}

class _ArtistDetailSheet extends StatelessWidget {
  const _ArtistDetailSheet({
    required this.future,
    required this.fallback,
    required this.savedIds,
    required this.onToggleSaved,
    required this.isFollowing,
    required this.onToggleFollow,
  });
  final Future<EotArtistDetail?> future;
  final EotArtist fallback;
  final Set<String> savedIds;
  final Future<void> Function(EotEvent event) onToggleSaved;
  final bool isFollowing;
  final VoidCallback onToggleFollow;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
    decoration: const BoxDecoration(
      color: EotTheme.panel,
      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      border: Border(top: BorderSide(color: EotTheme.purpleDeep)),
    ),
    child: FutureBuilder<EotArtistDetail?>(
      future: future,
      builder: (context, snapshot) {
        final detail = snapshot.data;
        final artist = detail?.artist ?? fallback;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 28),
          children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: EotTheme.muted.withValues(alpha: .45), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 20),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipOval(
                child: SizedBox(width: 78, height: 78, child: artist.photoUrl.isEmpty
                  ? Container(color: EotTheme.raised, alignment: Alignment.center, child: const Icon(Icons.mic_none_rounded, color: EotTheme.purple, size: 32))
                  : Image.network(artist.photoUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: EotTheme.raised, alignment: Alignment.center, child: const Icon(Icons.mic_none_rounded, color: EotTheme.purple, size: 32)))),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(artist.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                  if (artist.verified) const Icon(Icons.verified_rounded, color: EotTheme.purple),
                ]),
                if (artist.genre.isNotEmpty) Text(artist.genre, style: const TextStyle(color: EotTheme.purple, fontSize: 12)),
                if (artist.verified) const Text('Verified by EOT', style: TextStyle(color: EotTheme.muted, fontSize: 10)),
              ])),
            ]),
            if (artist.bio.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(artist.bio, style: const TextStyle(color: EotTheme.silver, fontSize: 12, height: 1.55)),
            ],
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: onToggleFollow,
                icon: Icon(isFollowing ? Icons.check_rounded : Icons.person_add_alt_1_rounded, size: 16),
                label: Text(isFollowing ? 'Following' : 'Follow artist'),
              ),
            ),
            if (artist.websiteUrl.isNotEmpty || artist.instagramUrl.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (artist.websiteUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _openArtistLink(context, artist.websiteUrl),
                    icon: const Icon(Icons.language_rounded, size: 16),
                    label: const Text('Website'),
                  ),
                if (artist.instagramUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _openArtistLink(context, artist.instagramUrl),
                    icon: const Icon(Icons.camera_alt_outlined, size: 16),
                    label: const Text('Instagram'),
                  ),
              ]),
            ],
            if (snapshot.connectionState == ConnectionState.waiting) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator(color: EotTheme.purple)),
            ],
            if (snapshot.hasError || (snapshot.connectionState == ConnectionState.done && detail == null))
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: Text('Artist details could not be refreshed. The saved catalogue information is shown instead.', style: TextStyle(color: EotTheme.muted, fontSize: 11)),
              ),
            if (detail != null) ...[
              const SizedBox(height: 20),
              Row(children: [
                const Expanded(child: Text('Linked upcoming events', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                Text('${detail.events.length}', style: const TextStyle(color: EotTheme.purple, fontSize: 11)),
              ]),
              const SizedBox(height: 10),
              if (detail.events.isEmpty)
                const Text('No published upcoming events linked to this artist.', style: TextStyle(color: EotTheme.muted, fontSize: 11)),
              for (final event in detail.events)
                EotEventCard(
                  event: event,
                  isSaved: savedIds.contains(event.id),
                  onToggleSaved: () => onToggleSaved(event),
                ),
            ],
          ],
        );
      },
    ),
  );
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.tour,
    required this.savedIds,
    required this.onToggleSaved,
  });
  final EotTour tour;
  final Set<String> savedIds;
  final Future<void> Function(EotEvent event) onToggleSaved;

  @override
  Widget build(BuildContext context) => EotInteractiveScale(child: Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.symmetric(horizontal: 13),
    decoration: BoxDecoration(
      color: EotTheme.panel,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: EotTheme.border),
    ),
    child: Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        iconColor: EotTheme.purple,
        collapsedIconColor: EotTheme.muted,
        title: Row(children: [
          const Icon(Icons.route_rounded, color: EotTheme.purple, size: 17),
          const SizedBox(width: 8),
          Expanded(child: Text(tour.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
          Text('${tour.stops.length} STOPS', style: const TextStyle(fontSize: 9, color: EotTheme.muted, letterSpacing: 1)),
        ]),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final stop in tour.stops)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(color: EotTheme.raised, borderRadius: BorderRadius.circular(20)),
                child: Text('${stop.city.isEmpty ? 'City TBA' : stop.city} · ${_shortDate(stop.eventDate)}', style: const TextStyle(color: EotTheme.silver, fontSize: 9)),
              ),
          ]),
        ),
        children: [
          const SizedBox(height: 8),
          for (final stop in tour.stops)
            EotEventCard(
              event: stop,
              isSaved: savedIds.contains(stop.id),
              onToggleSaved: () => onToggleSaved(stop),
            ),
        ],
      ),
    ),
  ));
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

Future<void> _openArtistLink(BuildContext context, String value) async {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || !uri.hasAuthority || !(uri.scheme == 'https' || uri.scheme == 'http')) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This artist link is not valid.')));
    return;
  }
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this artist link.')));
  }
}

String _shortDate(DateTime? date) => date == null ? 'Date TBA' : '${date.day} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][date.month - 1]}';
