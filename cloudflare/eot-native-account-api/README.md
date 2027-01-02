# EOT Native Account API

This is a separate Cloudflare Worker for the Flutter-native Android, iOS, macOS and Windows clients. It uses the existing EOT account service for identity and the existing `eot-audience-app-db` D1 database for account-owned data.

## Security model

- The client completes the existing EOT/Floot Google OAuth flow in the external browser.
- The client stores only the server-issued `floot_built_app_session` cookie value in the operating system's secure credential store.
- Each account API request sends that value in the `X-EOT-Session` header over HTTPS.
- The Worker calls EOT's `/_api/auth/session` endpoint server-to-server. It does not trust an account ID sent by the client.
- The Worker derives the account ID from the user returned by the validated session endpoint.
- The validated session response can rotate the session token using `X-EOT-Session-Renewed`.
- There is no admin key, Floot OAuth client secret, or JWT signing key in the Flutter app or this Worker.
- The `/health` route is public and contains no account data. Authenticated account routes return 401 when no valid session is provided.

## Routes

| Method | Route | Purpose |
|---|---|---|
| GET | `/health` | Service health |
| GET | `/api/account/me` | Current user, profile, achievement settings, saved events, followed artists and points |
| GET / PUT | `/api/account/profile` | Read or update the current account profile |
| GET / PUT | `/api/account/achievement-settings` | Read or update achievement-card preferences |
| GET | `/api/account/points` | Read linked total and weekly points |
| PUT / DELETE | `/api/account/saved-events/:eventId` | Save or unsave an existing EOT event |
| GET | `/api/account/saved-events` | List saved event IDs |
| PUT / DELETE | `/api/account/followed-artists/:artistId` | Follow or unfollow a published EOT artist |
| GET | `/api/account/followed-artists` | List followed artist IDs |

All paths other than `/health` require a valid EOT session.

## D1 migration

The migration `migrations/0001_account_owned_data.sql` adds only three tables:

- `user_saved_events`
- `user_artist_follows`
- `achievement_account_links`

It does not alter or delete the existing EOT events, artists, user profile, achievement participants or points ledger. Foreign keys ensure that saved-event and followed-artist rows reference existing EOT records.

The existing `user_profiles` and `achievement_profile_settings` tables are reused, keyed by the verified EOT account ID.

## Existing achievement points

The Worker first looks for an achievement participant whose ID exactly matches the verified EOT account ID. If the existing EOT participant uses a different ID, an authorized EOT operator must create a row in `achievement_account_links` after verifying ownership. The native app never creates that link and never invents points.

## Deploy

The deployed Worker name is `eot-native-account-api`; it is bound to `eot-audience-app-db` as `DB`. Its `workers.dev` endpoint is:

`https://eot-native-account-api.eventsontrack-team.workers.dev`

From this directory, with an authorized Cloudflare CLI session:

```bash
npx wrangler d1 migrations apply eot-audience-app-db --remote
npx wrangler deploy
```

The migration has already been applied to the live D1 database and the Worker has been separately uploaded. The GitHub Actions validation workflow also checks `/health` and verifies that anonymous access to `/api/account/me` returns HTTP 401.

## Compatibility

Keep this account API separate from `eot-audience-app`. It should not alter the existing public event catalogue Worker or its admin endpoints. Do not expose D1 account IDs, OAuth client secrets or admin credentials in client apps.
