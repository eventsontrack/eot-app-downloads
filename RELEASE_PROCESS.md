# EOT Release Process

## 1. Versioning

Use semantic version numbers in the form MAJOR.MINOR.PATCH (for example, 1.0.0). Tag GitHub releases as vMAJOR.MINOR.PATCH. Use the same user-facing version across platform builds where the app release is functionally equivalent.

Do not create a release tag or claim a release exists until the actual signed packages are ready.

## 2. Recommended asset names

Use consistent, human-readable names that include product, platform, architecture where relevant, and version.

- Android: EOT-Android-vX.Y.Z.apk
- Windows x64: EOT-Windows-x64-vX.Y.Z.exe or the actual signed MSIX/MSI package format
- macOS universal: EOT-macOS-universal-vX.Y.Z.dmg or signed PKG
- Release metadata: release-manifest.json
- Checksums: SHA256SUMS.txt (generated automatically after release publication)

Do not rename an installer after checksums are generated. If a file changes, rerun the checksum workflow.

## 3. Build and verification gate

Before publication, confirm all of the following:

- The package is built from the intended production source; record its exact Floot release ID and source digest.
- The exact original EOT square emblem artwork is embedded as the native app icon; no generated or substituted artwork is used.
- Package signing is valid and belongs to the intended publisher/developer.
- The installer opens and installs on a clean supported device.
- The installed app launches and key user flows work.
- The package is scanned and its SHA-256 checksum is calculated from the final file.
- Release notes accurately describe changes and known limitations.

Never use a native build slot for a speculative retry, icon experiment, preview, or unfinished source. Native/desktop builds require the project owner's explicit authorization.

## 4. Prepare a draft release

1. Create a DRAFT GitHub Release for the matching vX.Y.Z tag.
2. Attach the final platform installer files (Android, Windows, and/or macOS).
3. Copy docs/release-manifest.template.json to release-manifest.json and fill only the platforms actually included in this release.
4. Record the final source digest, app version, release date, package details, SHA-256 hashes, download URLs, and signing verification.
5. Attach release-manifest.json to the draft.
6. Run the GitHub Actions workflow **EOT release preflight** and provide the draft tag.
7. Fix every error and rerun preflight. Keep the release in draft until it passes.

The preflight verifies tag/version consistency, source digest, exact app-icon verification flag, platform distribution URLs, file names, file attachments, SHA-256 formatting, signing flags, and macOS notarization flag. It does not build, sign, notarize, or independently inspect the contents of an installer; those checks must be completed on the actual files.

## 5. Publish

1. Publish the draft only after preflight passes.
2. The workflow .github/workflows/release-checksums.yml automatically downloads the published assets, generates SHA256SUMS.txt, and attaches it to that same release.
3. Confirm the checksum workflow succeeded, then download the uploaded assets and verify their SHA-256 hashes against the attached file.
4. Only then add the exact asset URL to the existing EOT admin release desk.

To regenerate checksums for an existing release, manually run **Generate release SHA-256 checksums** under the repository's Actions tab and provide the existing release tag.

For iOS, use an App Store or TestFlight URL issued by Apple's distribution workflow. Do not present a raw IPA as a general public install link. An IPA may be used only through a valid, appropriately signed and provisioned distribution process.

## 6. Portal update

The existing public EOT download portal remains the single audience-facing download page:

https://events-on-track-download.pages.dev/

Update the relevant Android, iOS, Windows, or macOS URL using the existing admin release desk. Do not create a second download website or a parallel release database. After saving, open the public portal on a signed-out browser/device and test each published link.

The portal's release API recognizes these distributions:
- Android: apk or play_store
- iOS: app_store or testflight for public release use
- Windows: msix, exe, msi, or zip
- macOS: dmg, pkg, mac_app_store, or zip

## 7. Rollback

If a release is defective or a link is wrong:

- Remove or mark the affected release unavailable in the portal immediately.
- Preserve the release record and notes for traceability.
- Publish a corrected patch version rather than silently replacing a binary under the same version.
- Regenerate checksums for every corrected asset.
