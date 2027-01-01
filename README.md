# Events On Track — Official App Releases

This repository is the official release-asset home for the **Events On Track (EOT)** applications.

- **Audience download portal:** https://events-on-track-download.pages.dev/
- **Repository:** https://github.com/eventsontrack/eot-app-downloads
- **Supported platforms:** Android, iOS, Windows, and macOS.

The download portal remains the single public entry point. Once a release has been built, signed, tested, and published here (or made available through the relevant official iOS distribution channel), its verified download URL is entered into the portal's existing release desk.

## Release status

No installer package is currently published. Do not treat a platform as downloadable until a real, correctly signed build is attached to a release and the portal points to that exact asset.

## Where downloads live

Attach versioned installer files to **GitHub Releases**. Do not commit large installer binaries to the Git history. Keep release notes, platform guidance, release manifests, and checksum instructions in this repository.

## Platform distribution

| Platform | Public distribution |
|---|---|
| Android | Signed APK attached to a GitHub Release, after installation and signature checks; or the official Google Play URL. |
| iOS | Official App Store or TestFlight distribution. A generic IPA is not a public install link. |
| Windows | Signed installer/package attached to a GitHub Release. |
| macOS | Developer ID-signed and notarized DMG or PKG, or the Mac App Store. |

See [PLATFORM_GUIDE.md](PLATFORM_GUIDE.md) before publishing any platform build.

## Integrity and hashing

- This repository was created with GitHub's **SHA-1 Git object format**. That setting concerns Git objects and commits.
- Installer integrity checks use **SHA-256**. The release workflow generates and attaches SHA256SUMS.txt after a GitHub Release is published.
- Never publish a checksum for a file that has not been independently hashed from the final release artifact.

## Draft release preflight

Before making a release public:

1. Create a **draft** GitHub Release with the intended vMAJOR.MINOR.PATCH tag.
2. Attach the final signed binaries and a completed release-manifest.json, based on the repository template.
3. Open the Actions tab and run **EOT release preflight** with that draft tag.
4. Fix every failed check. Only publish after the preflight passes.
5. After publication, the separate checksum workflow attaches SHA256SUMS.txt.

The preflight workflow validates release metadata and attached assets. It does not build, sign, notarize, or upload installers.

## Before publishing

1. Confirm the build is the intended EOT production version and record its exact Floot source release ID and source digest.
2. Verify the official EOT app icon is embedded in the native package using the exact supplied artwork; do not redraw or substitute it.
3. Check code signing, installation, launch, and core event-discovery flows on a clean device.
4. Verify native clients use the shared Cloudflare backend and meet [the native data-sync contract](docs/NATIVE_CLIENT_SYNC_CONTRACT.md), including multi-city tours and scheduled event archiving.
5. Create a draft GitHub Release and run the preflight described above.
6. Publish the release only after all checks pass. The checksum workflow then generates and attaches SHA256SUMS.txt.
7. For iOS, publish through App Store Connect/TestFlight and record the official distribution URL.
8. Update the matching platform URL in the existing EOT download portal release desk, then test the public portal link end-to-end.

Never upload signing keys, provisioning profiles, admin credentials, API tokens, private user data, or other secrets to this public repository.

See RELEASE_PROCESS.md and docs/ONE_PASS_BUILD_HANDOFF.md for the full sequence.
