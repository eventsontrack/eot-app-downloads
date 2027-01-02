# EOT One-Pass Native Build Handoff

This document is designed to keep the limited Floot native-build allowance protected. Do not start a native build, desktop build, mobile build, test build, or publish operation that can start a build until the project owner explicitly authorizes it.

## Work that can be completed before using a build slot

- Establish a real native-rendered application source for Android, iOS, macOS and Windows. The release-asset repository is not the native app source.
- Use the EOT Cloudflare Worker and existing D1 database as the single source of truth for event, artist, tour, announcement and account-related data. Do not create platform-specific copies of the live catalogue.
- Implement and test the shared API, realtime invalidation, reconnect and cache-reconciliation requirements in [NATIVE_CLIENT_SYNC_CONTRACT.md](NATIVE_CLIENT_SYNC_CONTRACT.md). The device cache uses transactional SQLite; existing SharedPreferences Saved/follow/cache records migrate once into SQLite and remain the rollback source until release QA is complete.
- Keep the iOS five-destination glass bottom capsule and the macOS glass desktop rail, including the shared frosted header, action buttons, search/filter controls, popup menus and sheets. macOS must retain its glass desktop rail even in a narrow window; Android and Windows retain their existing EOT navigation styling.
- Resolve the account-sync security gate: the current Worker audit (2 January 2027) found public profile/leaderboard reads but only admin-key-protected profile/points writes, with no verified OAuth/OIDC identity provider or native session exchange. Identify the actual EOT sign-in provider and implement authenticated self-service profile and achievement routes which derive identity from a verified server-side session. Never put `PANEL_ACCESS` or any admin key in a client or trust a client-supplied account ID.
- Configure native push only after the real FCM/APNs credentials, app identifiers and token-registration API are available. The existing `PUSH_PUBLIC`/`PUSH_SIGNING_KEY` bindings are for web push, not proof of native push support.
- Implement and test the native-rendered controls, navigation, transitions, motion, accessibility and platform-specific interactions in [NATIVE_UX_AND_INTERACTION_SPEC.md](NATIVE_UX_AND_INTERACTION_SPEC.md). Do not use WebView, WKWebView, WebView2 or an embedded browser as the app's screen layer.
- Finish and save all desired app code, admin, privacy/terms, profile, event-sharing, review, and reporting changes.
- Run type checks, unit tests, static review, native widget tests and source-level QA without invoking a native build.
- Run `native-client/test/glass_navigation_test.dart` and verify all five destinations, the iOS bottom capsule, the macOS desktop glass rail, actual selection callbacks and reduced-motion behaviour before freezing the source.
- Confirm package ID, app version, platform identifiers, permissions, icons, splash settings, deep links, signing configuration and entitlements for all four platforms. Android must use the supplied EOT legacy and adaptive launcher icons, and its release signing key must remain private.
- Use `native-client/assets/branding/eot-official-app-icon.webp` as the canonical 512×512 source for Android legacy/round/adaptive icons, iOS, macOS, Windows and in-app branding. CI validates generated dimensions, Android alpha masks and the header image against the canonical emblem. Inspect the exact mark inside every actual package after the authorized build; never redraw or substitute it.
- Freeze the final native source and record its version/commit, backend contract version, API compatibility and source digest.
- Complete the download portal and GitHub release-preflight setup.
- Prepare a draft GitHub Release and release-manifest.json only after actual packages exist.

## GitHub Flutter package workflow

- The separate `.github/workflows/package-native-clients.yml` workflow supports `workflow_dispatch` and a narrowly scoped push request. Only a change to `.github/eot-native-package-trigger.txt` on `main` starts the push run; normal app/source pushes and pull requests do not.
- It first runs Flutter analysis/tests and then builds only the selected Android/iOS/macOS/Windows targets on standard GitHub-hosted runners. It uploads artifacts with SHA-256 files for 7 days.
- It is not a Floot build and does not use Floot's two reserved native-build units.
- Android debug produces a test APK; Android release requires the owner's long-lived keystore via Actions secrets and produces signed APK/AAB outputs.
- iOS artifacts are unsigned device app bundles. The free Apple Personal Team can be used for limited owner-device Xcode testing; TestFlight/App Store distribution requires paid Apple Developer Program membership.
- macOS artifacts are unsigned/unnotarized .app ZIP and DMG files until Developer ID signing/notarization is available.
- Windows artifacts include a complete x64 app-folder ZIP and a per-user Inno Setup installer EXE (both unsigned). Microsoft Store submission additionally requires a verified Partner Center app identity and an MSIX/MSIXBundle package.
- Follow [FLUTTER_RELEASE_AND_ACCOUNT_SETUP.md](FLUTTER_RELEASE_AND_ACCOUNT_SETUP.md) for account and signing steps. The owner has authorized the initial all-platform debug packaging run only; further runs and release-mode signing require a new explicit request.

## Build-window sequence (only after explicit owner approval)

1. Re-read Floot publish status and confirm the remaining native-build allowance.
2. Re-read the saved native source state and version/digest; do not rely on an earlier snapshot.
3. Confirm the owner authorizes the exact platform/build actions to be started. Never assume the two monthly slots can be spent automatically.
4. Before spending a slot, verify whether the chosen native build service can package multiple platforms together and confirm exactly how each target set is charged. Do not assume two monthly build units automatically cover four separate installers. If the target/slot mapping is unclear or the intended outputs do not fit the allowance, stop before building and ask the owner to choose priorities.
5. Build only the authorized native targets. Avoid retries or speculative test builds.
6. Save the returned package files immediately. Record version, build number, source commit/digest, backend API compatibility and build result.
7. Verify the exact original EOT emblem is embedded in every built package.
8. Verify package IDs, signing, installation, launch, real native navigation and the core event-discovery flows.
9. For Android, capture the signed APK (or the official Play distribution URL), version code, package ID, minimum Android version, architecture, signature verification, and SHA-256.
10. For iOS, use App Store Connect/TestFlight and capture the official URL, bundle ID, build number, signing, and supported iOS version. Do not offer a generic IPA as a universal public download.
11. For Windows, verify package format, architecture, minimum Windows version, publisher signature, install, upgrade, and uninstall.
12. For macOS outside the Mac App Store, verify Developer ID signing, notarization, architecture, Gatekeeper launch, and install.
13. Create a DRAFT GitHub Release, attach the final binaries, and attach a completed release-manifest.json based on docs/release-manifest.template.json.
14. Run EOT release preflight from the GitHub Actions tab against the draft tag. Fix every failed check before publication.
15. Publish the GitHub Release. The checksum workflow then generates and attaches SHA256SUMS.txt.
16. Download the published assets again and compare their SHA-256 hashes against the generated file.
17. Enter the exact release URL, checksum, version, build number, package information, signature information, and release notes into the existing EOT Admin Release Desk.
18. Verify the public download portal from a signed-out browser/device. Check the correct platform link, file download, and installation instructions.
19. For iOS, enter the official App Store/TestFlight URL and test the destination separately.

## Hard stop rules

- Never use a native build allowance for a preview, speculative retry, icon experiment, or unfinished source.
- Never publish dummy download links, placeholder versions, fake checksums, or unverified packages.
- Do not mark a platform published until its real artifact/distribution URL and integrity/signing checks are complete.
- Do not expose signing certificates, provisioning profiles, API keys, admin keys, or personal data in GitHub.
- Do not create a second public download portal or enable paid R2 storage as a workaround.
