# EOT Native Account API

This Worker is a separate account-data service for the native Flutter clients. It is intentionally separate from `eot-audience-app`, so the live event/catalogue API is not replaced.

## Deployment

- Worker: `eot-native-account-api`
- Public base URL: `https://eot-native-account-api.eventsontrack-team.workers.dev`
- Binding: `DB` → existing EOT D1 database `eot-audience-app-db`
- Authentication authority: existing EOT Floot OAuth session service at `https://events-on-track.floot.app/_api/auth/session`
- The Worker has no copied admin key, OAuth client secret, JWT signing secret, or client-supplied account ID.

## Session trust model

1. The Flutter app completes EOT's existing Google OAuth flow in the system browser.
2. EOT consumes its one-use temporary token and issues the existing `floot_built_app_session` cookie.
3. The app stores the session token using platform secure storage and sends it only over HTTPS as `X-EOT-Session`.
4. This Worker forwards the token to EOT's `/_api/auth/session` endpoint in the cookie header.
5. The Worker accepts only the user returned by that server-verified session and derives `account_id` from the verified numeric user ID. Client-supplied account IDs are ignored.
6. If EOT rolls the session cookie, the Worker returns the replacement in `X-EOT-Session-Renewed`; the Flutter client saves it back to secure storage.

The Worker does not log session tokens. All account responses are marked `Cache-Control: no-store`.

## Endpoints

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Public service health |
| GET | `/api/account/me` | Private account snapshot, profile, achievement settings, Saved events, follows and points status |
| GET / PUT | `/api/account/profile` | Read or update the signed-in user's profile |
| GET / PUT | `/api/account/achievement-settings` | Read or update private achievement-card preferences |
| GET | `/api/account/points` | Read points only when an EOT participant record can be safely linked |
| GET | `/api/account/saved-events` | List the signed-in user's Saved events |
| PUT / DELETE | `/api/account/saved-events/{eventId}` | Save or remove one published/archived event |
| GET | `/api/account/followed-artists` | List the signed-in user's followed artists |
| PUT / DELETE | `/api/account/followed-artists/{artistId}` | Follow or unfollow one published artist |

Every `/api/account/*` route requires a valid EOT session. Every D1 account query is scoped to the server-verified account ID.

## Additive D1 migration

The Worker uses existing `user_profiles`, `achievement_profile_settings`, `achievement_participants`, `achievement_points_ledger`, `events` and `artists` tables.

It adds only:
- `user_saved_events` — account-to-event saved state
- `user_artist_follows` — account-to-artist follow state
- `achievement_account_links` — a future verified mapping when an EOT app account ID differs from the achievement participant ID

No existing rows were deleted or rewritten by this migration.

## Current limits

- The Worker is deployed and its D1 binding and workers.dev subdomain settings have been confirmed through the Cloudflare API. A public HTTP health check and end-to-end signed-in request still need a remote runner test.
- Points return `linked: false` until the matching participant record exists under the account ID or an explicit account-to-participant mapping is populated. The Worker never guesses that mapping.
- Push notifications and native-device token registration are not part of this service yet.
- This service does not expose admin points-award mutations or the admin key.
