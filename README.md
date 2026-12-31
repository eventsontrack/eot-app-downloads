# Events On Track — Official App Releases

This repository is the official release-asset home for the **Events On Track (EOT)** applications.

- **Audience download portal:** https://events-on-track-download.pages.dev/
- **Repository:** https://github.com/eventsontrack/eot-app-downloads
- **Supported platforms:** Android, iOS, Windows, and macOS.

The download portal remains the single public entry point. Once a release has been built, signed, tested, and published here (or made available through the relevant official iOS distribution channel), its verified download URL is entered into the portal's existing release desk.

## Release status

No installer package is published by this repository setup commit. Do not treat a platform as downloadable until a real, correctly signed build is attached to a release and the portal points to that exact asset.

## Where downloads live

Attach versioned installer files to **GitHub Releases**. Do not commit large installer binaries to the Git history. Keep release notes, platform guidance, and checksum instructions in this repository.

## Platform distribution

| Platform | Public distribution |
|---|---|
| Android | Signed APK attached to a GitHub Release, after installation and signature checks. |
| iOS | Official App Store or TestFlight distribution. A generic IPA is not a public install link. |
| Windows | Signed installer/package attached to a GitHub Release. |
| macOS | Developer ID-signed and notarized DMG or PKG attached to a GitHub Release. |

See [PLATFORM_GUIDE.md](PLATFORM_GUIDE.md) before publishing any platform build.

## Integrity and hashing

- This repository was created with GitHub's **SHA-1 Git object format**. That setting concerns Git objects and commits.
- Installer integrity checks must use **SHA-256**. Publish a `SHA256SUMS.txt` file alongside each release's binaries and verify it after upload.
- Never publish a checksum for a file that has not been independently hashed from the final release artifact.

## Before publishing

1. Confirm the build is the intended EOT production version and platform.
2. Verify the official EOT app icon is embedded in the native package using the exact supplied artwork; do not redraw or substitute it.
3. Check code signing, installation, launch, and core event-discovery flows on a clean device.
4. Create a versioned GitHub Release and attach the final installer files (Android/Windows/macOS). After publishing, the repository's GitHub Actions workflow automatically generates and attaches `SHA256SUMS.txt`.
5. For iOS, publish through App Store Connect/TestFlight and record the official distribution URL.
6. Update the matching platform URL in the existing EOT download portal release desk, then test the public portal link end-to-end.

Never upload signing keys, provisioning profiles, admin credentials, API tokens, private user data, or other secrets to this public repository.

For release steps and naming conventions, see [RELEASE_PROCESS.md](RELEASE_PROCESS.md).
