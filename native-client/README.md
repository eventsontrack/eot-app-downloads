# EOT Native Client — Preparation Source

This folder is the source for a genuine native-rendered EOT application for Android, iOS, macOS and Windows. It is not a web app embedded in a WebView.

## Current implementation

- Flutter-rendered navigation and screens for Discover, Saved, Achievements, Updates and Profile.
- iOS frosted-glass five-tab capsule and macOS frosted-glass desktop navigation rail, with a shared smoky graphite surface, silver rim, one-shot specular reflection, spring-eased moving selection capsule and animated icon swap. Android and Windows retain their own EOT styling.
- Coordinated motion across all platforms: layered fade/slide/scale page transitions, animated navigation icon/label states and subtle pressed/hover depth on event cards, respecting system reduced-motion settings.
- Adaptive mobile bottom navigation and desktop navigation rail; macOS always retains the glass sidebar at narrow and wide window sizes.
- EOT black / silver / neon-purple visual direction, with purple selected-tab treatment rather than browser-style blue focus blocks.
- Event discovery with search, city and category filters.
- Event detail sheets with event dates, multiple artists, venue, organiser, ticket partner, ticket opening and native share-sheet integration.
- Artist cards that open live artist details and linked published events.
- Explicit multi-city tour grouping using the EOT Admin Portal tags eot_tour_id: and eot_tour_name:. Stops are sorted by their actual event dates; tours are never inferred from artist names alone.
- Cloud catalogue sync for events, artists, cities, announcements and published promotional banners through the existing EOT Cloudflare Worker.
- Enriched event/artist responses for verification and organiser/ticketing profile metadata.
- Realtime invalidation through the existing Worker WebSocket, reconnect/backoff, foreground refresh and a low-frequency polling fallback.
- Compressed local catalogue cache for offline reading. The cached catalogue is restored at launch and reconciled with the live server when connectivity returns.
- Compressed archived-history snapshot cache. Previously fetched past events remain readable offline and are refreshed from the server on the next successful connection.
- Device-local Saved items with event snapshots. A saved event remains visible when it disappears from the active upcoming feed.
- Followed-artist radar with the next published events for each followed artist. Guest follows remain device-local and are merged into the verified EOT account on first sign-in; authenticated follows are stored in the shared D1 database.
- Cached public weekly leaderboard and winners for offline viewing; new totals and published winners reconcile from the Worker when online.
- Public weekly achievement leaderboard data from the EOT Worker.
- A Past Events view backed by the read-only archived-events API, with pagination and explicit archived labels.

## Single source of truth

The existing EOT Cloudflare Worker and original D1 database remain authoritative. No new event database or copied production catalogue is created.

API base:

https://eot-audience-app.eventsontrack-team.workers.dev

Key endpoints:
- GET /api/app-sync — published events, artists, active cities and announcements.
- GET /api/events — enriched published event records.
- GET /api/artists — published artist directory with EOT verification fields.
- GET /api/banners — currently active published promotional banners.
- GET /api/events/archive?limit=40&offset=0 — paginated archived event history, archived records only.
- GET /api/artists/{id-or-slug} — artist details and linked published events.
- GET /api/achievements/weekly — public weekly leaderboard/winners only.
- GET /api/realtime?shard=0..15 — realtime invalidation channel. Event, artist, city, announcement and banner change messages trigger a canonical catalogue refresh.

## Event archiving

The EOT Worker already archives expired published events on its scheduled India-time job. The native client never decides archive status from a device clock. Because the active event endpoints return published events only, the next reconciliation naturally removes server-archived events from Discover/upcoming lists. Saved references remain visible with a "not in upcoming feed" note.

The Past Events screen reads `GET /api/events/archive` and shows only records whose server status is `archived`. Draft, hidden and cancelled records are not included. Previously fetched archive history is cached for offline reading, then reconciled when connectivity returns. The app uses the server's archive state and never decides archive status from the device clock.

## Account, profile and saved-list sync

The native app uses the existing EOT account system rather than creating a second user directory.

- Google sign-in opens EOT's existing OAuth flow in the external browser. The app stores the resulting server-issued `floot_built_app_session` value in the operating system's secure credential store.
- Every account-data request is authenticated. The separate `eot-native-account-api` Worker validates the session with EOT server-to-server and derives the account ID from the verified response; the app cannot choose or impersonate an account ID.
- Saved event IDs and followed artist IDs are stored in the existing `eot-audience-app-db` D1 database. Device-only guest selections are migrated to the verified account on first sign-in. Local SQLite remains a cache/offline layer.
- Member bio, city, favourite genres/artists, visibility toggles and achievement-card theme/accent/layout/preferences are read and written through the same authenticated `/_api/user/member_profile` endpoint used by the EOT website. The source of truth for these fields is the existing Floot/Postgres member-profile record, not a second D1 profile row.
- The native app never includes `PANEL_ACCESS`, an admin key, the Floot OAuth client secret or a JWT signing secret.
- Points are read only from existing EOT achievement records. They appear only when the account is already linked to the correct achievement participant, either by a verified ID match or an operator-approved `achievement_account_links` row. The app never invents points or creates that link.
- The public weekly leaderboard remains available independently of personal sign-in.

The Flutter tests cover the OAuth/session flow, authenticated account requests, saved/followed routes, website member-profile reads/writes and the native profile settings screen. A real owner sign-in and authenticated read/write test on a physical device is still required before treating the account integration as production-verified. Native push credentials and device notification delivery are also still pending.

## Local installation and store signing

See [the practical installation and store-signing guide](../docs/LOCAL_INSTALL_AND_STORE_SIGNING.md) for Android ABI selection and ADB diagnostics, iOS Personal Team signing, macOS local testing and Microsoft Store options.

The Android packaging workflow produces separate ARM64, ARMv7 and x86_64 APKs as well as a universal APK. Use the APK that matches the device ABI when troubleshooting a native-library or architecture error.

## Platform project files

The android/, ios/, macos/ and windows/ folders contain separate platform project scaffolds and source configuration. Android includes a real FlutterActivity entry point, Gradle project, INTERNET permission, EOT dark launch screen, legacy launcher icons and Android 8+ adaptive icon resources. GitHub Actions has produced debug packages for Android, Windows and macOS, plus an unsigned iOS app bundle. These are development builds only; no platform has completed real-device QA.

Application ID / bundle identifier: in.eventsontrack.app

The exact EOT emblem supplied by the project owner is stored as the 512×512 canonical source at `assets/branding/eot-official-app-icon.webp`. The tooling script `tooling/generate_platform_icons.py` derives Android legacy density and correctly layered adaptive/round icons, iOS and macOS asset-catalog icons, iOS launch images, the Windows ICO, and all in-app header/compatibility image assets from that single source. GitHub Actions regenerates and validates the complete icon set on source changes. No text, redraw, recolouring or alternate logo is introduced. Do not substitute generic Flutter placeholder artwork.

Android release signing is intentionally not configured with a committed key. A private upload keystore and local key.properties must be supplied only at release time; never use the debug signing configuration for a public release.

## Build packages (manual workflow only)

The GitHub Actions workflow `.github/workflows/package-native-clients.yml` can package Android, iOS, macOS and Windows from this Flutter source. It supports manual builds and a narrow marker-only push trigger; ordinary source pushes do not package apps, and no Floot native-build units are used. Read [the packaging/account guide](../docs/FLUTTER_RELEASE_AND_ACCOUNT_SETUP.md) before any package run. The workflow first runs analysis/tests, uploads platform artifacts with SHA-256 checksums, and retains the artifacts for 7 days. Android release mode requires a long-lived owner-kept keystore configured as GitHub Actions secrets. iOS output is unsigned without Apple signing; macOS output is not Developer ID signed/notarized; Windows output includes an unsigned app-folder ZIP and per-user Inno Setup installer EXE.

## Run source checks

Install Flutter stable, then from this directory:

    flutter pub get
    flutter analyze --no-fatal-infos
    flutter test

The GitHub Actions workflow performs platform-scaffold generation, dependency resolution, Dart analysis and unit tests only. It deliberately does not run flutter build, compile installers or invoke Floot native-build operations.

## Launch guardrails

The EOT owner has reserved both Floot native-build slots for the official launch. Do not trigger any Floot Android/iOS or desktop/native build until the owner explicitly authorizes it. Source checks and GitHub commits do not use those Floot build slots.


The local SQLite cache is a device-side performance/offline layer only. The shared EOT Cloudflare Worker remains authoritative. Existing SharedPreferences data is migrated once and retained for rollback safety.
