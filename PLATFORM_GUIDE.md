# EOT Platform Distribution Guide

This guide describes the publication requirements. It does not mean that installers have already been built or uploaded.

## Current Flutter packaging workflow

The separate .github/workflows/package-native-clients.yml workflow on the default branch supports manual dispatch and a narrowly scoped push trigger. Only a change to .github/eot-native-package-trigger.txt on main requests a push build; ordinary app-source pushes do not. It checks out the native-client-preparation source branch by default, runs Flutter analysis/tests, and packages the selected target(s). It does not use Floot's native-build allowance.

- Android debug: installable debug APK. Android release: signed APK and AAB after the long-lived owner keystore is supplied as Actions secrets.
- iOS: zipped, unsigned device .app bundle; not an IPA, TestFlight or App Store upload.
- macOS: zipped .app; release mode also creates a DMG. Xcode ad-hoc signing only; no Developer ID signing or notarization.
- Windows x64: complete application ZIP plus an Inno Setup per-user installer EXE. Neither is Authenticode-signed; no MSIX Store package is produced.
- Artifacts and SHA-256 manifests are uploaded to the Actions run for 7 days. Nothing is automatically published to stores or to a GitHub Release.

See docs/FLUTTER_RELEASE_AND_ACCOUNT_SETUP.md for the developer-account constraints and signing setup. The owner has authorized the initial all-platform debug packaging run; do not start release-mode packaging or further repeat runs without a new authorization.

## Android

- Publish a production-signed APK for direct installation, or a signed AAB through Google Play.
- The shared Flutter native client includes a separate Android project using application ID `in.eventsontrack.app`; this source scaffold is not itself an APK/AAB.
- Android release signing reads a private `android/key.properties` and keystore supplied locally by the owner. Without that key, release output remains unsigned; the debug certificate must never be used for a public release.
- If the build output is an Android App Bundle (`.aab`), remember that it is not a normal direct-install APK; use the appropriate Play distribution route or generate a signed APK.
- Verify package ID, version name/code, minimum Android version, signature, and install/upgrade behavior.
- Test a clean install and an upgrade over the previous production version.
- Attach the APK and a SHA-256 checksum file to the matching GitHub Release.

## iOS

- Distribute publicly through the App Store, or through TestFlight for beta testing.
- Confirm Apple signing, provisioning, bundle ID, entitlements, and the final app icon.
- Put the official App Store/TestFlight URL in the EOT portal.
- A raw IPA is not a universal public download mechanism. Ad Hoc, enterprise, or other private distribution requires the correct Apple account, signing, provisioning, and eligibility.

## Windows

- Choose the actual supported package format produced by the Windows build pipeline (for example, signed EXE/MSI or MSIX).
- Verify architecture, minimum Windows version, publisher/signature, installation, upgrade, and uninstall.
- If distributing MSIX, include any required dependencies and clear installation instructions.
- Attach the final signed package and SHA-256 checksum to the matching GitHub Release.

## macOS

- Publish a Developer ID-signed and notarized DMG or PKG for public distribution outside the Mac App Store, or use the Mac App Store route.
- Verify architecture (Apple silicon / Intel / universal), minimum macOS version, signing, notarization, Gatekeeper behavior, install, and launch.
- Attach the final package and SHA-256 checksum to the matching GitHub Release.

## EOT app icon requirement

The canonical artwork is `native-client/assets/branding/eot-official-app-icon.webp` (512×512), sourced from the exact image supplied by the project owner. All platform icon outputs must be regenerated from this one source:

- Android: legacy density icons, a transparent-corner round icon, and an adaptive foreground that uses the black icon-background layer for the artwork's negative space.
- iOS: the App Store/iPhone/iPad asset catalog and iOS launch image set.
- macOS: the macOS asset catalog.
- Windows: the multi-resolution `app_icon.ico` referenced by the Windows runner resources.
- Flutter header and compatibility image assets: generated from the same canonical artwork.

Do not redraw, stylize, recolour, add text, substitute a monogram, or use the horizontal wordmark as a replacement. Source CI validates the canonical source and generated dimensions/alpha behaviour. Before marking a platform ready, verify the exact emblem is embedded in its actual native package; source-level asset checks are not a substitute for that final package inspection.
