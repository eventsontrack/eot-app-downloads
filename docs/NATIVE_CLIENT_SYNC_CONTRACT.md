# EOT Native Client — Shared Data Sync Contract

Status: implementation contract for the standalone Android, iOS, macOS and Windows clients. This document does not claim that native installers have been built.

## Non-negotiable client architecture

- Build one shared **Flutter/Dart native-rendered client** for Android, iOS, macOS and Windows.
- Render the app with Flutter's native UI renderer. Do not load the EOT website in a WebView, WKWebView, WebView2, or browser wrapper.
- The Cloudflare EOT Worker and its existing D1 database remain the single authoritative source of EOT data.
- The installed app may maintain a local cache for speed/offline reading, but that cache is never a separate source of truth. Do not seed production records into the installer.
- All four platforms use the same API contract, data models, event IDs and account identity. Do not create platform-specific event or artist databases.

## Existing backend

Base URL:

`https://eot-audience-app.eventsontrack-team.workers.dev`

The live Worker is `eot-audience-app`; the existing D1 database contains the canonical `events`, `artists`, `cities`, `announcements`, `user_profiles`, and achievement tables. Do not create a replacement database or migrate the current records as part of native-client work.

### Initial public sync

Use `GET /api/app-sync` as the first-load/reconciliation endpoint. The Worker currently returns:

- `ok`, `generated_at`, `changed_at`
- `events[]` — published event records, normalized by the Worker
- `artists[]` — published artist records
- `announcements[]`
- `cities[]` — active cities

Event records retain the Worker event columns, including the stable event `id`, title, category, city/state, venue/address, event date and optional end date, start time, description, poster URL, ticket URL/partner, organizer, status, artist ID, media type, age limit, and timestamps. The Worker normalizes `artists` into an array (falling back to the legacy single `artist` value), `tags` into an array, and `featured` into a boolean.

The separate `GET /api/events` route also returns event records with organizer/ticket-partner profiles and artist verification metadata.

### Artists

Use `GET /api/artists` or the artists array in `/api/app-sync` for the published artist catalogue. Fields include stable `id`, `name`, `slug`, `bio`, `genre`, `photo_url`, `website_url`, `instagram_url`, `featured`, and verification metadata.

Use `GET /api/artists/{id-or-slug}` for a single artist and its linked published events. Event artist associations must support both the stable `artist_id` and the normalized multi-artist `artists[]` names; do not assume every older event has an `artist_id`.

### Multi-city tours

The current multi-tour selector stores tour metadata in event tags, not a separate D1 tour table or dedicated event columns:

- `eot_tour_id:<stable-tour-id>`
- `eot_tour_name:<display-name>`

These tags are included in the normalized event `tags[]` returned by `/api/app-sync`. The native client must parse them and build tour groups from the shared event records:

1. Group only events with the exact same non-empty `eot_tour_id`.
2. Use `eot_tour_name` as the display name.
3. Display each stop using that event's own city, venue, date, time and ticket link.
4. Sort stops by event date, then stable event ID for a deterministic tie-break.
5. Do not infer tours from matching artist names, cities, titles or dates.
6. A tour is a presentation grouping, not a duplicated event record. The same event ID must remain stable in search, favourites and event details.

The backend currently has no events tagged with `eot_tour_id:`; the client must be ready before such records are added.

## Live updates and recovery

The Worker exposes a WebSocket at:

`wss://eot-audience-app.eventsontrack-team.workers.dev/api/realtime?shard=<0-15>`

The server accepts shard numbers 0 through 15. Select one shard consistently for a client installation. The Worker broadcasts update messages across its realtime shards, including `events_changed`, `artists_changed`, `announcements_changed`, and `cities_changed` (other feature updates may use `events_changed` as a general invalidation signal).

Native-client behaviour:

- Keep the socket connected while the app is active.
- On any relevant change message, fetch fresh canonical data from `/api/app-sync`; do not try to reconstruct full records from the notification payload.
- Reconnect with bounded exponential backoff after disconnects.
- Run a full reconciliation on app launch, return to foreground, network restoration and WebSocket reconnection.
- Keep a modest foreground polling fallback (for example, every 30–60 seconds) when the socket is unavailable. Do not poll aggressively.
- Use the Worker response timestamps for diagnostics and sync state. A disconnected or stale client must recover without reinstalling the app.

The WebSocket is an invalidation channel, not a second database. The HTTPS API remains authoritative.

## Automatic event archiving

The existing server-side archive system is already enabled in production:

- `app_settings.auto_archive_past_events = '1'`
- Worker Cron Trigger: `30 18 * * *` UTC, equivalent to **00:00 Asia/Kolkata**.
- The Worker archives published events when `COALESCE(NULLIF(end_date, ''), event_date)` is earlier than the current India-local date.
- Multi-day events therefore remain active through their `end_date`; single-day events use `event_date`.
- The archive operation changes the canonical event `status` to `archived` and broadcasts an `events_changed` invalidation message.

`GET /api/app-sync` deliberately returns only `status='published'` events. Therefore, after the scheduled archive runs, a native app's next reconciliation naturally removes the expired event from the active/upcoming catalogue. The client must not archive events locally or use its device timezone to decide archive status.

A read-only public archive-history endpoint is now available:

`GET /api/events/archive?limit=40&offset=0`

- Returns only records whose canonical database `status='archived'`; it does not expose drafts, hidden, deleted or cancelled records.
- Supports `limit` from 1 to 100 and a non-negative `offset`.
- Response includes `ok`, `events[]`, `total`, `limit`, `offset`, `nextOffset` (null when complete), and `generated_at`.
- Each event is normalized through the same `safeEvent` mapper as the active feed, preserving event ID, dates, artists, tags/tour metadata, poster and ticket fields.
- Native clients display archived records in Past Events, paginate using `nextOffset`, and keep them separate from the upcoming catalogue. They must never mark an event archived using the device clock.
- This route is read-only; only the scheduled Worker archive routine or an authorized admin operation changes event status.

## Android, offline durability and background sync

Android is part of the same four-platform Flutter client and uses the same app ID, API models, cache contract, tour grouping and archive behaviour. Its launcher assets must be generated from the supplied official EOT emblem for both legacy density buckets and Android adaptive icons. Its network permission is limited to internet access; do not request notification or location permissions until the relevant native feature is implemented and explained to the user.

The current app uses the Worker WebSocket for live invalidation, a 45-second foreground fallback, and reconciliation on app resume. This is the authoritative live-sync path. For a later hardening phase, add a server-side catalogue revision/cursor and incremental sync endpoint so clients can fetch only changed event/artist/announcement records instead of repeatedly downloading the full catalogue. Include tombstones for deleted/unpublished records so local caches can remove stale items safely.

Structured event, archive, weekly-leaderboard, Saved-event and followed-artist cache records are stored in a local SQLite database with WAL and transactional writes. Existing SharedPreferences values are migrated once on first database open and retained for rollback safety. SharedPreferences should be reserved for small non-authoritative UI preferences; SQLite remains a device cache, never a separate source of truth. Before large-scale deployment, continue to monitor cache size and add explicit schema migrations as the local model evolves. Add an idempotent pending-write outbox for authenticated user actions (Saved events, follows and profile edits), with retry, server acknowledgement, conflict policy and per-account isolation. Use Android WorkManager, iOS background refresh and the appropriate desktop scheduling mechanism only as a best-effort supplement; WebSocket + foreground refresh must remain the primary live path.

For native push notifications, use FCM for Android and the corresponding APNs setup for iOS, with account/device registration and user opt-in. The existing Worker web-push endpoint is not itself proof that native push works.

## Accounts, profiles, points and achievements — security gate

The D1 schema contains `user_profiles`, `achievement_profile_settings`, `achievement_participants`, `achievement_points_ledger`, `achievement_weekly_periods` and `achievement_weekly_winners`.

A read-only inspection of the live `eot-audience-app` Worker on **2 January 2027** confirmed the current route and binding boundary:

- Public reads include `GET /api/public-profiles/{handle}` and `GET /api/achievements/weekly`.
- Private profile and points administration uses `/api/admin/user-profiles` and `/api/admin/achievements/points`. The Worker checks the admin credential before allowing any `/api/admin/*` route.
- The Worker currently binds the D1 database, `PANEL_ACCESS`, `PUSH_PUBLIC`, `PUSH_SIGNING_KEY` and the public realtime Durable Object. No OAuth/OIDC issuer, Google/Apple client configuration, user JWT signing key, refresh-token secret, or authenticated self-service route was found.
- The `session_id` accepted by `/api/analytics/track` is an anonymous analytics/session identifier, not proof of a signed-in EOT account.
- The push keys support the existing web-push path; they do not establish FCM/APNs registration for native devices.

Therefore, a secure user-self-service account/profile/points API and native-compatible sign-in/session exchange do **not currently exist in the verified Worker surface**.

Before implementing account-specific native sync:

- Identify and reuse EOT's real account identity provider and existing sign-in system.
- Add or verify authenticated self-service API routes that derive the account ID from a validated server-side session/token.
- Never trust a client-supplied `account_id` as proof of identity.
- Do not ship the admin key in any client, installer, source file or build configuration.
- Sync a user's profile, points ledger, achievements, weekly results, favourites and preferences only for the authenticated account.
- Keep public profile visibility and achievement opt-in rules enforced by the server.

Until that secure contract is confirmed, do not fake account sync or let a user read/write another account's records.

## Local cache and data integrity

- Cache canonical event, artist, city, announcement and safe public-profile data locally for responsive rendering.
- Key records by their existing backend IDs; do not generate new IDs on each sync.
- Apply updates/deletions from full reconciliation; remove locally cached published events that the authoritative feed no longer returns.
- Preserve all event fields, multi-artist arrays, tour tags, ticketing details, image URLs, event status and timestamps.
- Never overwrite newer backend data with an older cached snapshot.
- User-generated favourites/preferences may be cached locally only as pending state; commit them only through authenticated API routes once available.
- Provide visible last-synced state and a retry path, without blocking access to previously cached read-only content.

## Release/build guardrails

- Source changes and API work may continue without invoking a Floot native build.
- Do not call Floot mobile/native or desktop build paths until the owner explicitly authorizes them.
- Do not spend either of the two reserved Floot native-build slots during preparation, QA planning, previews or experiments.
- A future installable release must be built from the final shared source, then tested on actual iOS, macOS and Windows devices. Viewport screenshots do not replace native installation and runtime tests.
- Keep the existing EOT icon and release integrity requirements in `README.md`, `PLATFORM_GUIDE.md` and `docs/ONE_PASS_BUILD_HANDOFF.md`.
