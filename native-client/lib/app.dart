import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'data/eot_api.dart';
import 'data/eot_account_api.dart';
import 'data/eot_auth.dart';
import 'data/models.dart';
import 'data/native_store.dart';
import 'screens/achievements_screen.dart';
import 'screens/discover_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/updates_screen.dart';
import 'ui/ios_glass.dart';
import 'ui/motion.dart';
import 'ui/theme.dart';

class EotApp extends StatelessWidget {
  const EotApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Events On Track',
        debugShowCheckedModeBanner: false,
        theme: EotTheme.dark(glassChrome: defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS),
        home: const EotHomeShell(),
      );
}

class EotHomeShell extends StatefulWidget {
  const EotHomeShell({super.key});

  @override
  State<EotHomeShell> createState() => _EotHomeShellState();
}

class _EotHomeShellState extends State<EotHomeShell> with WidgetsBindingObserver {
  final EotApi _api = EotApi();
  final EotAuthService _auth = EotAuthService();
  late final EotAccountApi _accountApi = EotAccountApi(
    readSessionToken: _auth.readSessionToken,
    onSessionRotated: _auth.updateSessionToken,
  );
  final NativeStore _store = NativeStore();
  Timer? _pollTimer, _debounceTimer;
  EotSyncData? _data;
  Map<String, EotEvent> _savedSnapshots = {};
  Set<String> _savedIds = {};
  Set<String> _followedArtistIds = {};
  int _tab = 0;
  bool _loading = true, _syncing = false, _realtimeConnected = false, _refreshQueued = false;
  String? _error;
  DateTime? _lastSynced;
  EotWeeklyLeaderboard? _weeklyLeaderboard;
  EotAuthUser? _authUser;
  EotAccountSnapshot? _accountSnapshot;
  bool _authBusy = false, _accountSyncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
    unawaited(_restoreAuth());
    _api.watchRealtime(
      _queueRefresh,
      onConnectionChanged: (connected) {
        if (mounted) setState(() => _realtimeConnected = connected);
      },
    );
    _pollTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _refresh();
        if (_authUser != null) unawaited(_syncAccountSnapshot());
      }
    });
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait([
      _store.savedIds(),
      _store.savedSnapshots(),
      _store.cachedCatalogue(),
      _store.followedArtistIds(),
      _store.cachedWeeklyLeaderboard(),
    ]);
    final saved = results[0] as Set<String>;
    final snapshots = results[1] as Map<String, EotEvent>;
    final cached = results[2] as CachedEotCatalogue?;
    final followedArtistIds = results[3] as Set<String>;
    final cachedLeaderboard = results[4] as EotWeeklyLeaderboard?;
    if (mounted) {
      setState(() {
        _savedIds = saved;
        _savedSnapshots = snapshots;
        _followedArtistIds = followedArtistIds;
        _weeklyLeaderboard = cachedLeaderboard;
        if (cached != null) {
          _data = cached.data;
          _lastSynced = cached.cachedAt;
          _loading = false;
        }
      });
    }
    await _refresh();
  }

  Future<void> _restoreAuth() async {
    try {
      final user = await _auth.currentUser();
      if (!mounted) return;
      if (user != null) {
        setState(() => _authUser = user);
        await _syncAccountSnapshot();
        return;
      }
      final recovered = await _auth.resumePendingLogin();
      if (!mounted || recovered == null) return;
      setState(() => _authUser = recovered);
      await _syncAccountSnapshot();
    } catch (_) {
      // Keep public EOT discovery usable when account sync is offline.
    }
  }

  Future<void> _syncAccountSnapshot() async {
    if (_accountSyncing || _authUser == null) return;
    _accountSyncing = true;
    if (mounted) setState(() {});
    try {
      var snapshot = await _accountApi.fetchSnapshot();

      // Migrate anonymous guest choices once, then remove anything already
      // transferred or permanently invalid from the device-only store. This
      // prevents a later account from inheriting another account's choices
      // and prevents the next refresh from re-saving an item removed elsewhere.
      final localSaved = await _store.savedIds();
      final localFollowed = await _store.followedArtistIds();
      final retrySaved = <String>{};
      final retryFollowed = <String>{};

      for (final eventId in localSaved.difference(snapshot.savedEventIds)) {
        try {
          await _accountApi.setEventSaved(eventId, true);
        } catch (error) {
          if (error is EotAccountApiException && error.statusCode == 401) rethrow;
          if (error is! EotAccountApiException ||
              error.statusCode == null ||
              error.statusCode! >= 500 ||
              error.statusCode == 429) {
            retrySaved.add(eventId);
          }
        }
      }
      for (final artistId in localFollowed.difference(snapshot.followedArtistIds)) {
        try {
          await _accountApi.setArtistFollowed(artistId, true);
        } catch (error) {
          if (error is EotAccountApiException && error.statusCode == 401) rethrow;
          if (error is! EotAccountApiException ||
              error.statusCode == null ||
              error.statusCode! >= 500 ||
              error.statusCode == 429) {
            retryFollowed.add(artistId);
          }
        }
      }

      if (localSaved.isNotEmpty || localFollowed.isNotEmpty) {
        // Do not clear guest records until a fresh account snapshot confirms
        // the result of the migration.
        snapshot = await _accountApi.fetchSnapshot();
        for (final eventId in localSaved) {
          if (!retrySaved.contains(eventId) ||
              snapshot.savedEventIds.contains(eventId)) {
            await _store.remove(eventId);
          }
        }
        for (final artistId in localFollowed) {
          if (!retryFollowed.contains(artistId) ||
              snapshot.followedArtistIds.contains(artistId)) {
            await _store.setArtistFollowed(artistId, false);
          }
        }
      }

      final cloudSnapshots = <String, EotEvent>{};
      for (final json in snapshot.savedEvents) {
        final event = EotEvent.fromJson(json);
        if (event.id.isNotEmpty) cloudSnapshots[event.id] = event;
      }
      if (!mounted) return;
      setState(() {
        _accountSnapshot = snapshot;
        _savedIds = snapshot.savedEventIds;
        _savedSnapshots = cloudSnapshots;
        _followedArtistIds = snapshot.followedArtistIds;
      });
    } catch (error) {
      if (!mounted) return;
      if (error is EotAccountApiException && error.statusCode == 401) {
        // Remove the expired account session and immediately restore this
        // device's own local view so another person's cloud choices are never
        // left visible after an account switch.
        await _auth.logout();
        final local = await Future.wait([
          _store.savedIds(),
          _store.savedSnapshots(),
          _store.followedArtistIds(),
        ]);
        if (!mounted) return;
        setState(() {
          _authUser = null;
          _accountSnapshot = null;
          _savedIds = local[0] as Set<String>;
          _savedSnapshots = local[1] as Map<String, EotEvent>;
          _followedArtistIds = local[2] as Set<String>;
        });
      }
    } finally {
      _accountSyncing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _signIn() async {
    if (_authBusy) return;
    setState(() => _authBusy = true);
    try {
      final user = await _auth.signInWithGoogle(acceptedLegal: true);
      if (!mounted) return;
      setState(() => _authUser = user);
      await _syncAccountSnapshot();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You are signed in to your EOT account.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  Future<void> _signOut() async {
    if (_authBusy) return;
    setState(() => _authBusy = true);
    try {
      await _auth.logout();
      final results = await Future.wait([
        _store.savedIds(),
        _store.savedSnapshots(),
        _store.followedArtistIds(),
      ]);
      if (!mounted) return;
      setState(() {
        _authUser = null;
        _accountSnapshot = null;
        _savedIds = results[0] as Set<String>;
        _savedSnapshots = results[1] as Map<String, EotEvent>;
        _followedArtistIds = results[2] as Set<String>;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have signed out of your EOT account.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  void _queueRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), _refresh);
  }

  Future<EotArchivedPage> _loadArchivedPage(int offset) async {
    try {
      final page = await _api.fetchArchivedEvents(offset: offset);
      await _store.saveArchivedPage(page);
      return page;
    } catch (error) {
      if (offset == 0) {
        final cached = await _store.cachedArchivedPage();
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<void> _refresh() async {
    if (_syncing) {
      _refreshQueued = true;
      return;
    }
    _syncing = true;
    if (mounted) {
      setState(() {
        if (_data == null) _loading = true;
        if (_data == null) _error = null;
      });
    }
    try {
      final results = await Future.wait([_api.fetchSync(), _api.fetchWeeklyLeaderboard()]);
      final next = results[0] as EotSyncData;
      final leaderboard = results[1] as EotWeeklyLeaderboard?;
      await _store.saveCatalogue(next);
      if (leaderboard != null) await _store.saveWeeklyLeaderboard(leaderboard);
      await _store.refreshSnapshots(next.events);
      final saved = _authUser == null ? await _store.savedIds() : _savedIds;
      final snapshots = _authUser == null ? await _store.savedSnapshots() : _savedSnapshots;
      if (!mounted) return;
      setState(() {
        _data = next;
        if (_authUser == null) {
          _savedIds = saved;
          _savedSnapshots = snapshots;
        }
        _lastSynced = DateTime.now();
        _weeklyLeaderboard = leaderboard ?? _weeklyLeaderboard;
        _error = null;
        _loading = false;
      });
      if (_authUser != null) unawaited(_syncAccountSnapshot());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    } finally {
      _syncing = false;
      final shouldRefreshAgain = _refreshQueued;
      _refreshQueued = false;
      if (mounted) setState(() {});
      if (shouldRefreshAgain && mounted) {
        unawaited(Future<void>.microtask(_refresh));
      }
    }
  }

  Future<void> _toggleArtistFollow(EotArtist artist) async {
    if (artist.id.isEmpty) return;
    final wasFollowing = _followedArtistIds.contains(artist.id);
    if (_authUser != null) {
      try {
        await _accountApi.setArtistFollowed(artist.id, !wasFollowing);
        if (!mounted) return;
        final next = {..._followedArtistIds};
        if (wasFollowing) {
          next.remove(artist.id);
        } else {
          next.add(artist.id);
        }
        setState(() => _followedArtistIds = next);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(wasFollowing ? 'Removed from your EOT artist radar' : 'Following this artist on your EOT account'),
            duration: const Duration(milliseconds: 1500),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString()), behavior: SnackBarBehavior.floating),
        );
      }
      return;
    }

    await _store.setArtistFollowed(artist.id, !wasFollowing);
    final ids = await _store.followedArtistIds();
    if (!mounted) return;
    setState(() => _followedArtistIds = ids);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(wasFollowing ? 'Removed from your artist radar' : 'Added to your artist radar on this device'),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleSaved(EotEvent event) async {
    final wasSaved = _savedIds.contains(event.id);
    if (_authUser != null) {
      try {
        await _accountApi.setEventSaved(event.id, !wasSaved);
        if (!mounted) return;
        final ids = {..._savedIds};
        final snapshots = {..._savedSnapshots};
        if (wasSaved) {
          ids.remove(event.id);
          snapshots.remove(event.id);
        } else {
          ids.add(event.id);
          snapshots[event.id] = event;
        }
        setState(() {
          _savedIds = ids;
          _savedSnapshots = snapshots;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(wasSaved ? 'Removed from your EOT Saved events' : 'Saved to your EOT account'),
            duration: const Duration(milliseconds: 1500),
            behavior: SnackBarBehavior.floating,
            action: wasSaved ? null : SnackBarAction(label: 'Undo', onPressed: () => _toggleSaved(event)),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString()), behavior: SnackBarBehavior.floating),
        );
      }
      return;
    }

    if (wasSaved) {
      await _store.remove(event.id);
    } else {
      await _store.save(event);
    }
    final ids = await _store.savedIds();
    final snapshots = await _store.savedSnapshots();
    if (!mounted) return;
    setState(() { _savedIds = ids; _savedSnapshots = snapshots; });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(wasSaved ? 'Removed from Saved' : 'Saved on this device'),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        action: wasSaved ? null : SnackBarAction(label: 'Undo', onPressed: () => _toggleSaved(event)),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      unawaited(_restoreAuth());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _debounceTimer?.cancel();
    _api.dispose();
    _accountApi.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final pages = <Widget>[
      DiscoverScreen(
        events: data?.events ?? const [],
        artists: data?.artists ?? const [],
        banners: data?.banners ?? const [],
        onOpenArtist: _api.fetchArtistDetail,
        followedArtistIds: _followedArtistIds,
        onToggleArtistFollow: _toggleArtistFollow,
        cities: data?.cities ?? const [],
        savedIds: _savedIds,
        onToggleSaved: _toggleSaved,
        onRefresh: _refresh,
        onLoadArchived: _loadArchivedPage,
        loading: _loading,
        error: _error,
      ),
      SavedScreen(
        ids: _savedIds,
        currentEvents: data?.events ?? const [],
        snapshots: _savedSnapshots,
        onToggleSaved: _toggleSaved,
      ),
      AchievementsScreen(
        leaderboard: _weeklyLeaderboard,
        accountPoints: _accountSnapshot?.points,
        accountSignedIn: _authUser != null,
      ),
      UpdatesScreen(
        announcements: data?.announcements ?? const [],
        events: data?.events ?? const [],
        savedIds: _savedIds,
        onToggleSaved: _toggleSaved,
        onRefresh: _refresh,
      ),
      ProfileScreen(
        user: _authUser,
        authBusy: _authBusy,
        onSignIn: _signIn,
        onSignOut: _signOut,
        accountSnapshot: _accountSnapshot,
        accountSyncing: _accountSyncing,
        onSaveProfile: _accountApi.updateProfile,
        onSaveAchievementSettings: _accountApi.updateAchievementSettings,
      ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final platform = Theme.of(context).platform;
      final isIOS = platform == TargetPlatform.iOS;
      final isMacOS = platform == TargetPlatform.macOS;
      final desktop = isMacOS || (!isIOS && constraints.maxWidth >= 820);
      final nav = _EotNavigation(selected: _tab, onSelected: (index) => setState(() => _tab = index), desktop: desktop);
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(lastSynced: _lastSynced, syncing: _syncing, offline: _error != null && data != null, realtimeConnected: _realtimeConnected, onRefresh: _refresh),
              Expanded(
                child: Row(
                  children: [
                    if (desktop) nav,
                    Expanded(
                      child: Stack(
                        children: [
                          for (var index = 0; index < pages.length; index++)
                            Positioned.fill(
                              child: AnimatedSlide(
                                offset: _tab == index ? Offset.zero : const Offset(0.015, 0),
                                duration: MediaQuery.of(context).disableAnimations
                                    ? Duration.zero
                                    : const Duration(milliseconds: 210),
                                curve: Curves.easeOutCubic,
                                child: AnimatedOpacity(
                                  opacity: _tab == index ? 1 : 0,
                                  duration: MediaQuery.of(context).disableAnimations
                                      ? Duration.zero
                                      : const Duration(milliseconds: 190),
                                  curve: Curves.easeOutCubic,
                                  child: AnimatedScale(
                                    scale: _tab == index ? 1 : .985,
                                    duration: MediaQuery.of(context).disableAnimations
                                        ? Duration.zero
                                        : const Duration(milliseconds: 250),
                                    curve: Curves.easeOutCubic,
                                    child: IgnorePointer(
                                      ignoring: _tab != index,
                                      child: TickerMode(
                                        enabled: _tab == index,
                                        child: pages[index],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!desktop) nav,
            ],
          ),
        ),
      );
    });
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.lastSynced, required this.syncing, required this.offline, required this.realtimeConnected, required this.onRefresh});
  final DateTime? lastSynced;
  final bool syncing, offline, realtimeConnected;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final platform = Theme.of(context).platform;
    final isIOS = platform == TargetPlatform.iOS;
    final isGlassPlatform = isIOS || platform == TargetPlatform.macOS;
    final horizontal = width >= 820 ? 26.0 : 20.0;
    final compact = isIOS && width < 390;
    final row = Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset(
            'assets/branding/eot-app-icon.png',
            width: compact ? 36 : 43,
            height: compact ? 36 : 43,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: compact ? 36 : 43,
              height: compact ? 36 : 43,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFCFB9F2), Color(0xFF6C587F)],
                ),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: EotTheme.silver, size: 24),
            ),
          ),
        ),
        SizedBox(width: compact ? 8 : 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('EVENTS ON TRACK', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 10 : 13, letterSpacing: compact ? 1.1 : 2.1, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text('YOUR EVENT, OUR PASSION.', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: EotTheme.muted, fontSize: compact ? 7 : 9, letterSpacing: compact ? .6 : 1.6)),
        ])),
        Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: compact ? 6 : 7),
          decoration: BoxDecoration(
            color: isGlassPlatform ? const Color(0x33FFFFFF) : EotTheme.panel,
            borderRadius: BorderRadius.circular(30),
            border: isGlassPlatform ? Border.all(color: const Color(0x55FFFFFF), width: .7) : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFFB995FF), shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(syncing ? (compact ? 'SYNC' : 'SYNCING') : offline ? 'OFFLINE' : realtimeConnected ? 'LIVE' : (compact ? 'WAIT' : 'RECONNECTING'),
              style: TextStyle(color: realtimeConnected && !offline ? EotTheme.purple : EotTheme.muted, fontSize: compact ? 8 : 10, letterSpacing: compact ? .5 : 1.2, fontWeight: FontWeight.w800)),
          ]),
        ),
        SizedBox(width: compact ? 5 : 8),
        IconButton(
          tooltip: lastSynced == null ? 'Refresh EOT data' : 'Last synced ${_relativeTime(lastSynced!)} · Refresh',
          onPressed: onRefresh,
          icon: const Icon(Icons.sync_rounded),
          color: EotTheme.silver,
          style: IconButton.styleFrom(
            backgroundColor: isGlassPlatform ? const Color(0x22FFFFFF) : EotTheme.panel,
            minimumSize: Size(compact ? 36 : 48, compact ? 36 : 48),
            padding: EdgeInsets.all(compact ? 6 : 8),
            side: BorderSide(color: isGlassPlatform ? const Color(0x55FFFFFF) : EotTheme.border),
          ),
        ),
      ],
    );

    if (isGlassPlatform) {
      return EotFrostedSurface(
        margin: const EdgeInsets.fromLTRB(10, 8, 10, 6),
        padding: const EdgeInsets.fromLTRB(13, 9, 11, 9),
        radius: 23,
        child: row,
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(horizontal, 15, horizontal, 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: EotTheme.border, width: .6))),
      child: row,
    );
  }
}

class _EotNavigation extends StatelessWidget {
  const _EotNavigation({required this.selected, required this.onSelected, required this.desktop});
  final int selected;
  final ValueChanged<int> onSelected;
  final bool desktop;
  static const _items = [
    (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Achievements'),
    (Icons.campaign_outlined, Icons.campaign_rounded, 'Updates'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    if (desktop && Theme.of(context).platform == TargetPlatform.macOS) {
      return EotGlassNavigationRail(selectedIndex: selected, onDestinationSelected: onSelected);
    }
    if (desktop) {
      return Container(
        width: 92,
        decoration: const BoxDecoration(border: Border(right: BorderSide(color: EotTheme.border, width: .6))),
        child: Column(
          children: [
            const SizedBox(height: 22),
            for (var i = 0; i < _items.length; i++)
              _NavItem(item: _items[i], selected: selected == i, desktop: true, onTap: () => onSelected(i)),
          ],
        ),
      );
    }
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return EotGlassBottomNavigation(selectedIndex: selected, onDestinationSelected: onSelected);
    }
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0C0A11),
        border: Border(top: BorderSide(color: EotTheme.border, width: .7)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(child: _NavItem(item: _items[i], selected: selected == i, desktop: false, onTap: () => onSelected(i))),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.item, required this.selected, required this.desktop, required this.onTap});
  final (IconData, IconData, String) item;
  final bool selected, desktop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final motionDuration = reduceMotion ? Duration.zero : const Duration(milliseconds: 190);
    Widget animatedIcon(double size) => AnimatedSwitcher(
          duration: motionDuration,
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: .78, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              ),
              child: child,
            ),
          ),
          child: Icon(
            selected ? item.$2 : item.$1,
            key: ValueKey(selected ? 'selected-${item.$3}' : 'idle-${item.$3}'),
            color: selected ? EotTheme.purple : EotTheme.muted,
            size: size,
          ),
        );

    return EotInteractiveScale(
      child: Padding(
      padding: EdgeInsets.symmetric(horizontal: desktop ? 8 : 3, vertical: desktop ? 6 : 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          splashColor: reduceMotion ? Colors.transparent : EotTheme.purple.withValues(alpha: .10),
          highlightColor: reduceMotion ? Colors.transparent : EotTheme.purple.withValues(alpha: .04),
          hoverColor: EotTheme.purple.withValues(alpha: .07),
          focusColor: EotTheme.purple.withValues(alpha: .12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: motionDuration,
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(horizontal: desktop ? 8 : 5, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0x332A1D3B) : Colors.transparent,
              borderRadius: BorderRadius.circular(19),
              border: selected ? Border.all(color: const Color(0x557D5AA4), width: .7) : Border.all(color: Colors.transparent),
            ),
            child: desktop
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedScale(
                      scale: selected && !reduceMotion ? 1.08 : 1,
                      duration: motionDuration,
                      curve: Curves.easeOutBack,
                      child: animatedIcon(22),
                    ),
                    const SizedBox(height: 6),
                    AnimatedDefaultTextStyle(
                      duration: motionDuration,
                      curve: Curves.easeOutCubic,
                      style: TextStyle(fontSize: 10, color: selected ? EotTheme.purple : EotTheme.muted, fontWeight: selected ? FontWeight.w800 : FontWeight.w500),
                      child: Text(item.$3),
                    ),
                  ])
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedContainer(
                      duration: motionDuration,
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: selected ? EotTheme.purple.withValues(alpha: .18) : Colors.transparent, borderRadius: BorderRadius.circular(20)),
                      child: AnimatedScale(
                        scale: selected && !reduceMotion ? 1.08 : 1,
                        duration: motionDuration,
                        curve: Curves.easeOutBack,
                        child: animatedIcon(22),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: motionDuration,
                        curve: Curves.easeOutCubic,
                        style: TextStyle(fontSize: 9, color: selected ? EotTheme.purple : EotTheme.muted, fontWeight: selected ? FontWeight.w800 : FontWeight.w500),
                        child: Text(item.$3, maxLines: 1),
                      ),
                    ),
                  ]),
          ),
        ),
      ),
    ));
  }
}

String _relativeTime(DateTime date) {
  final difference = DateTime.now().difference(date);
  if (difference.inSeconds < 20) return 'just now';
  if (difference.inMinutes < 1) return '${difference.inSeconds}s ago';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  return '${difference.inHours}h ago';
}
