import 'dart:convert';

class EotEvent {
  const EotEvent({
    required this.id, required this.title, required this.category,
    required this.city, required this.state, required this.venue,
    required this.address, required this.eventDate, required this.endDate,
    required this.startTime, required this.description, required this.posterUrl,
    required this.ticketUrl, required this.ticketPartner, required this.organizer,
    required this.artistId, required this.mediaType, required this.ageLimit,
    required this.createdAt, required this.updatedAt,
    required this.artists, required this.tags, required this.featured, required this.status,
    required this.organizerVerified, required this.ticketPartnerVerified,
    required this.organizerProfile, required this.ticketPartnerProfile,
    required this.artistVerification, required this.verifiedArtists,
  });

  final String id, title, category, city, state, venue, address, startTime;
  final String description, posterUrl, ticketUrl, ticketPartner, organizer, status;
  final String artistId, mediaType, ageLimit;
  final DateTime? eventDate, endDate, createdAt, updatedAt;
  final List<String> artists, tags, verifiedArtists;
  final bool featured, organizerVerified, ticketPartnerVerified;
  final Map<String, dynamic>? organizerProfile, ticketPartnerProfile;
  final List<Map<String, dynamic>> artistVerification;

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
      artistId: _clean(json['artist_id']), mediaType: _clean(json['media_type']).isEmpty ? 'image' : _clean(json['media_type']),
      ageLimit: _clean(json['age_limit']), createdAt: _parseDate(json['created_at']), updatedAt: _parseDate(json['updated_at']),
      artists: artistList, tags: _stringList(json['tags']),
      featured: _truthy(json['featured']), status: _clean(json['status']).isEmpty ? 'published' : _clean(json['status']),
      organizerVerified: _truthy(json['organizer_verified']),
      ticketPartnerVerified: _truthy(json['ticket_partner_verified']),
      organizerProfile: _mapOrNull(json['organizer_profile']),
      ticketPartnerProfile: _mapOrNull(json['ticket_partner_profile']),
      artistVerification: _mapList(json['artist_verification']),
      verifiedArtists: _stringList(json['verified_artists']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'category': category, 'city': city, 'state': state,
    'venue': venue, 'address': address, 'event_date': eventDate?.toIso8601String(),
    'end_date': endDate?.toIso8601String(), 'start_time': startTime,
    'description': description, 'poster_url': posterUrl, 'ticket_url': ticketUrl,
    'ticket_partner': ticketPartner, 'organizer': organizer, 'artist_id': artistId,
    'media_type': mediaType, 'age_limit': ageLimit, 'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(), 'artists': artists, 'tags': tags,
    'featured': featured, 'status': status,
    'organizer_verified': organizerVerified, 'ticket_partner_verified': ticketPartnerVerified,
    'organizer_profile': organizerProfile, 'ticket_partner_profile': ticketPartnerProfile,
    'artist_verification': artistVerification, 'verified_artists': verifiedArtists,
  };
}

class EotArtist {
  const EotArtist({
    required this.id, required this.name, required this.slug, required this.bio,
    required this.genre, required this.photoUrl, required this.websiteUrl,
    required this.instagramUrl, required this.featured, required this.verified,
    required this.verificationLabel,
  });
  final String id, name, slug, bio, genre, photoUrl, websiteUrl, instagramUrl, verificationLabel;
  final bool featured, verified;

  factory EotArtist.fromJson(Map<String, dynamic> json) => EotArtist(
    id: _clean(json['id']), name: _clean(json['name']), slug: _clean(json['slug']),
    bio: _clean(json['bio']), genre: _clean(json['genre']),
    photoUrl: _clean(json['photo_url']), websiteUrl: _clean(json['website_url']),
    instagramUrl: _clean(json['instagram_url']), featured: _truthy(json['featured']),
    verified: _truthy(json['is_verified']), verificationLabel: _clean(json['verification_label']),
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'slug': slug, 'bio': bio, 'genre': genre,
    'photo_url': photoUrl, 'website_url': websiteUrl, 'instagram_url': instagramUrl,
    'featured': featured, 'is_verified': verified, 'verification_label': verificationLabel,
  };
}

class EotAnnouncement {
  const EotAnnouncement({required this.id, required this.title, required this.message, required this.kind, required this.eventId, required this.createdAt});
  final String id, title, message, kind, eventId;
  final DateTime? createdAt;

  factory EotAnnouncement.fromJson(Map<String, dynamic> json) => EotAnnouncement(
    id: _clean(json['id']), title: _clean(json['title']), message: _clean(json['message']),
    kind: _clean(json['kind']).isEmpty ? 'update' : _clean(json['kind']),
    eventId: _clean(json['event_id']),
    createdAt: _parseDate(json['created_at']),
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'message': message, 'kind': kind, 'event_id': eventId,
    'created_at': createdAt?.toIso8601String(),
  };
}

class EotBanner {
  const EotBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.linkType,
    required this.linkUrl,
    required this.eventId,
    required this.sortOrder,
  });

  final String id, title, subtitle, imageUrl, linkType, linkUrl, eventId;
  final int sortOrder;

  factory EotBanner.fromJson(Map<String, dynamic> json) => EotBanner(
    id: _clean(json['id']),
    title: _clean(json['title']),
    subtitle: _clean(json['subtitle']),
    imageUrl: _clean(json['image_url']),
    linkType: _clean(json['link_type']).isEmpty ? 'none' : _clean(json['link_type']).toLowerCase(),
    linkUrl: _clean(json['link_url']),
    eventId: _clean(json['event_id']),
    sortOrder: int.tryParse('${json['sort_order'] ?? ''}') ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'image_url': imageUrl,
    'link_type': linkType,
    'link_url': linkUrl,
    'event_id': eventId,
    'sort_order': sortOrder,
  };
}

class EotSyncData {
  const EotSyncData({
    required this.events, required this.artists, required this.cities,
    required this.announcements, required this.banners, required this.generatedAt, required this.changedAt,
  });
  final List<EotEvent> events;
  final List<EotArtist> artists;
  final List<String> cities;
  final List<EotAnnouncement> announcements;
  final List<EotBanner> banners;
  final DateTime? generatedAt, changedAt;

  factory EotSyncData.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(dynamic value) {
      if (value is! List) return const [];
      return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return EotSyncData(
      events: rows(json['events']).map(EotEvent.fromJson).where((e) => e.id.isNotEmpty && e.status == 'published').toList(),
      artists: rows(json['artists']).map(EotArtist.fromJson).where((a) => a.id.isNotEmpty).toList(),
      cities: rows(json['cities']).map((e) => _clean(e['name'])).where((e) => e.isNotEmpty).toList(),
      announcements: rows(json['announcements']).map(EotAnnouncement.fromJson).toList(),
      banners: rows(json['banners']).map(EotBanner.fromJson).where((banner) => banner.id.isNotEmpty && banner.imageUrl.isNotEmpty).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      generatedAt: _parseDate(json['generated_at']), changedAt: _parseDate(json['changed_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'events': events.map((e) => e.toJson()).toList(),
    'artists': artists.map((a) => a.toJson()).toList(),
    'cities': cities.map((name) => {'name': name}).toList(),
    'announcements': announcements.map((a) => a.toJson()).toList(),
    'banners': banners.map((b) => b.toJson()).toList(),
    'generated_at': generatedAt?.toIso8601String(),
    'changed_at': changedAt?.toIso8601String(),
  };
}

class EotArchivedPage {
  const EotArchivedPage({
    required this.events,
    required this.total,
    required this.limit,
    required this.offset,
    required this.nextOffset,
    required this.generatedAt,
    this.isCached = false,
  });

  final List<EotEvent> events;
  final int total, limit, offset;
  final int? nextOffset;
  final DateTime? generatedAt;
  final bool isCached;

  factory EotArchivedPage.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'];
    final events = rawEvents is List
        ? rawEvents.whereType<Map>()
            .map((row) => EotEvent.fromJson(Map<String, dynamic>.from(row)))
            .where((event) => event.id.isNotEmpty && event.status == 'archived')
            .toList()
        : <EotEvent>[];
    return EotArchivedPage(
      events: events,
      total: int.tryParse('${json['total'] ?? ''}') ?? events.length,
      limit: int.tryParse('${json['limit'] ?? ''}') ?? events.length,
      offset: int.tryParse('${json['offset'] ?? ''}') ?? 0,
      nextOffset: json['nextOffset'] == null ? null : int.tryParse('${json['nextOffset']}'),
      generatedAt: _parseDate(json['generated_at']),
      isCached: _truthy(json['is_cached']),
    );
  }

  Map<String, dynamic> toJson() => {
    'ok': true,
    'events': events.map((event) => event.toJson()).toList(),
    'total': total,
    'limit': limit,
    'offset': offset,
    'nextOffset': nextOffset,
    'generated_at': generatedAt?.toIso8601String(),
    'is_cached': isCached,
  };
}

class EotArtistDetail {
  const EotArtistDetail({required this.artist, required this.events});
  final EotArtist artist;
  final List<EotEvent> events;

  factory EotArtistDetail.fromJson(Map<String, dynamic> json) {
    final rawArtist = json['artist'];
    final artist = rawArtist is Map
        ? EotArtist.fromJson(Map<String, dynamic>.from(rawArtist))
        : EotArtist.fromJson(const {});
    final rawEvents = json['events'];
    final events = rawEvents is List
        ? rawEvents.whereType<Map>()
            .map((row) => EotEvent.fromJson(Map<String, dynamic>.from(row)))
            .where((event) => event.id.isNotEmpty)
            .toList()
        : <EotEvent>[];
    return EotArtistDetail(artist: artist, events: events);
  }
}

class EotWeeklyEntry {
  const EotWeeklyEntry({required this.rank, required this.displayName, required this.points});
  final int rank, points;
  final String displayName;

  factory EotWeeklyEntry.fromJson(Map<String, dynamic> json) => EotWeeklyEntry(
    rank: int.tryParse('${json['rank'] ?? ''}') ?? 0,
    displayName: _clean(json['displayName'] ?? json['display_name']),
    points: int.tryParse('${json['points'] ?? ''}') ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'rank': rank,
    'displayName': displayName,
    'points': points,
  };
}

class EotWeeklyLeaderboard {
  const EotWeeklyLeaderboard({
    required this.weekStart, required this.weekEnd, required this.status,
    required this.leaderboard, required this.winners, required this.updatedAt,
  });
  final String weekStart, weekEnd, status;
  final List<EotWeeklyEntry> leaderboard, winners;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'weekStart': weekStart,
    'weekEnd': weekEnd,
    'status': status,
    'leaderboard': leaderboard.map((entry) => entry.toJson()).toList(),
    'winners': winners.map((entry) => entry.toJson()).toList(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory EotWeeklyLeaderboard.fromJson(Map<String, dynamic> json) {
    List<EotWeeklyEntry> parse(dynamic value) {
      if (value is! List) return [];
      return value.whereType<Map>().map((row) => EotWeeklyEntry.fromJson(Map<String, dynamic>.from(row))).toList();
    }
    return EotWeeklyLeaderboard(
      weekStart: _clean(json['weekStart']),
      weekEnd: _clean(json['weekEnd']),
      status: _clean(json['status']),
      leaderboard: parse(json['leaderboard']),
      winners: parse(json['winners']),
      updatedAt: _parseDate(json['updatedAt']),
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

Map<String, dynamic>? _mapOrNull(dynamic value) {
  if (value is! Map) return null;
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> _mapList(dynamic value) {
  if (value is! List) return [];
  return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

String _clean(dynamic value) => value == null ? '' : value.toString().trim();
bool _truthy(dynamic value) => value == true || value == 1 || value == '1' || value == 'true';
DateTime? _parseDate(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return null;
  return DateTime.tryParse(value.toString());
}
