import 'dart:convert';

class EotEvent {
  const EotEvent({
    required this.id, required this.title, required this.category,
    required this.city, required this.state, required this.venue,
    required this.address, required this.eventDate, required this.endDate,
    required this.startTime, required this.description, required this.posterUrl,
    required this.ticketUrl, required this.ticketPartner, required this.organizer,
    required this.artists, required this.tags, required this.featured, required this.status,
  });

  final String id, title, category, city, state, venue, address, startTime;
  final String description, posterUrl, ticketUrl, ticketPartner, organizer, status;
  final DateTime? eventDate, endDate;
  final List<String> artists, tags;
  final bool featured;

  String get tourId => _tagValue('eot_tour_id:');
  String get tourName => _tagValue('eot_tour_name:');

  String _tagValue(String prefix) {
    for (final tag in tags) {
      if (tag.toLowerCase().startsWith(prefix)) return tag.substring(prefix.length).trim();
    }
    return '';
  }

  factory EotEvent.fromJson(Map<String, dynamic> json) {
    final artistList = _stringList(json['artists']);
    if (artistList.isEmpty && _clean(json['artist']).isNotEmpty) artistList.add(_clean(json['artist']));
    return EotEvent(
      id: _clean(json['id']),
      title: _clean(json['title']).isEmpty ? 'Untitled event' : _clean(json['title']),
      category: _clean(json['category']).isEmpty ? 'Event' : _clean(json['category']),
      city: _clean(json['city']), state: _clean(json['state']),
      venue: _clean(json['venue']), address: _clean(json['address']),
      eventDate: _parseDate(json['event_date']), endDate: _parseDate(json['end_date']),
      startTime: _clean(json['start_time']), description: _clean(json['description']),
      posterUrl: _clean(json['poster_url']), ticketUrl: _clean(json['ticket_url']),
      ticketPartner: _clean(json['ticket_partner']), organizer: _clean(json['organizer']),
      artists: artistList, tags: _stringList(json['tags']),
      featured: _truthy(json['featured']),
      status: _clean(json['status']).isEmpty ? 'published' : _clean(json['status']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'category': category, 'city': city, 'state': state,
    'venue': venue, 'address': address, 'event_date': eventDate?.toIso8601String(),
    'end_date': endDate?.toIso8601String(), 'start_time': startTime,
    'description': description, 'poster_url': posterUrl, 'ticket_url': ticketUrl,
    'ticket_partner': ticketPartner, 'organizer': organizer, 'artists': artists,
    'tags': tags, 'featured': featured, 'status': status,
  };
}

class EotArtist {
  const EotArtist({
    required this.id, required this.name, required this.slug, required this.bio,
    required this.genre, required this.photoUrl, required this.websiteUrl,
    required this.instagramUrl, required this.featured, required this.verified,
  });
  final String id, name, slug, bio, genre, photoUrl, websiteUrl, instagramUrl;
  final bool featured, verified;

  factory EotArtist.fromJson(Map<String, dynamic> json) => EotArtist(
    id: _clean(json['id']), name: _clean(json['name']), slug: _clean(json['slug']),
    bio: _clean(json['bio']), genre: _clean(json['genre']),
    photoUrl: _clean(json['photo_url']), websiteUrl: _clean(json['website_url']),
    instagramUrl: _clean(json['instagram_url']), featured: _truthy(json['featured']),
    verified: _truthy(json['is_verified']),
  );
}

class EotAnnouncement {
  const EotAnnouncement({required this.id, required this.title, required this.message, required this.kind, required this.createdAt});
  final String id, title, message, kind;
  final DateTime? createdAt;

  factory EotAnnouncement.fromJson(Map<String, dynamic> json) => EotAnnouncement(
    id: _clean(json['id']), title: _clean(json['title']), message: _clean(json['message']),
    kind: _clean(json['kind']).isEmpty ? 'update' : _clean(json['kind']),
    createdAt: _parseDate(json['created_at']),
  );
}

class EotSyncData {
  const EotSyncData({
    required this.events, required this.artists, required this.cities,
    required this.announcements, required this.generatedAt, required this.changedAt,
  });
  final List<EotEvent> events;
  final List<EotArtist> artists;
  final List<String> cities;
  final List<EotAnnouncement> announcements;
  final DateTime? generatedAt, changedAt;

  factory EotSyncData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(dynamic value) {
      if (value is! List) return const [];
      return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return EotSyncData(
      events: rows(json['events']).map(EotEvent.fromJson).where((e) => e.id.isNotEmpty).toList(),
      artists: rows(json['artists']).map(EotArtist.fromJson).where((a) => a.id.isNotEmpty).toList(),
      cities: rows(json['cities']).map((e) => _clean(e['name'])).where((e) => e.isNotEmpty).toList(),
      announcements: rows(json['announcements']).map(EotAnnouncement.fromJson).toList(),
      generatedAt: _parseDate(json['generated_at']), changedAt: _parseDate(json['changed_at']),
    );
  }
}

class EotTour {
  const EotTour({required this.id, required this.name, required this.stops});
  final String id, name;
  final List<EotEvent> stops;
}

List<EotTour> groupTours(List<EotEvent> events) {
  final groups = <String, List<EotEvent>>{};
  final names = <String, String>{};
  for (final event in events) {
    if (event.tourId.isEmpty) continue;
    groups.putIfAbsent(event.tourId, () => []).add(event);
    if (event.tourName.isNotEmpty) names[event.tourId] = event.tourName;
  }
  final result = groups.entries.where((e) => e.value.length > 1).map((entry) {
    final stops = [...entry.value]..sort((a, b) {
      final dateCompare = (a.eventDate ?? DateTime(9999)).compareTo(b.eventDate ?? DateTime(9999));
      return dateCompare != 0 ? dateCompare : a.id.compareTo(b.id);
    });
    return EotTour(id: entry.key, name: names[entry.key] ?? 'EOT tour', stops: stops);
  }).toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}

List<String> _stringList(dynamic value) {
  if (value is List) return value.map(_clean).where((v) => v.isNotEmpty).toSet().toList();
  if (value is String && value.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) return decoded.map(_clean).where((v) => v.isNotEmpty).toSet().toList();
    } catch (_) {
      return value.split(RegExp(r'[,;|\n]')).map((v) => v.trim()).where((v) => v.isNotEmpty).toSet().toList();
    }
  }
  return [];
}
String _clean(dynamic value) => value == null ? '' : value.toString().trim();
bool _truthy(dynamic value) => value == true || value == 1 || value == '1' || value == 'true';
DateTime? _parseDate(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return null;
  return DateTime.tryParse(value.toString());
}
