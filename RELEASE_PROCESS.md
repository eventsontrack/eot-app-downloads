# EOT Release Process

## 1. Versioning

Use semantic version numbers in the form `MAJOR.MINOR.PATCH` (for example, `1.0.0`). Tag GitHub releases as `vMAJOR.MINOR.PATCH`. Use the same user-facing version across platform builds where the app release is functionally equivalent.

Do not create a release tag or claim a release exists until the actual signed packages are ready.

## 2. Recommended asset names

Use consistent, human-readable names that include product, platform, architecture where relevant, and version.

- Android: `EOT-Android-vX.Y.Z.apk`
- Windows x64: `EOT-Windows-x64-vX.Y.Z.exe` or the actual signed MSIX package format
- macOS universal: `EOT-macOS-universal-vX.Y.Z.dmg` or signed PKG
- Checksums: `SHA256SUMS.txt` (generated automatically after release publication)

Do not rename an installer after checksums are generated. If a file changes, rerun the checksum workflow.

## 3. Build and verification gate

Before publication, confirm all of the following:

- The package is built from the intended production source and version.
- The exact original EOT square emblem artwork is embedded as the native app icon; no generated or substituted artwork is used.
- Package signing is valid and belongs to the intended publisher/developer.
- The installer opens and installs on a clean supported device.
- The installed app launches and key user flows work.
- The package is scanned and its SHA-256 checksum is calculated from the final file.
- Release notes accurately describe changes and known limitations.

## 4. Publish

1. Create a GitHub Release for the matching `vX.Y.Z` tag.
2. Attach the final platform installer files (Android, Windows, and/or macOS) before publishing the release.
3. Add concise release notes, supported OS/architecture details, and any known limitations.
4. Publish the release. The GitHub Actions workflow `.github/workflows/release-checksums.yml` automatically downloads the published assets, generates `SHA256SUMS.txt`, and attaches it to that same release.
5. Confirm the checksum workflow succeeded, then download the uploaded assets and verify their SHA-256 hashes against the attached checksum file.
6. Only then add the exact asset URL to the existing EOT admin release desk.

To regenerate checksums for an existing release, manually run **Generate release SHA-256 checksums** under the repository's Actions tab and provide the existing release tag.

For iOS, use an App Store or TestFlight URL issued by Apple's distribution workflow. Do not present a raw IPA as a general public install link. An IPA may be used only through a valid, appropriately signed and provisioned distribution process.

## 5. Portal update

The existing public EOT download portal remains the single audience-facing download page:

https://events-on-track-download.pages.dev/

Update the relevant Android, iOS, Windows, or macOS URL using the existing admin release desk. Do not create a second download website or a parallel release database. After saving, open the public portal on a signed-out browser/device and test each published link.

## 6. Rollback

If a release is defective or a link is wrong:

- Remove or mark the affected release unavailable in the portal immediately.
- Preserve the release record and notes for traceability.
- Publish a corrected patch version rather than silently replacing a binary under the same version.
- Regenerate checksums for every corrected asset.
