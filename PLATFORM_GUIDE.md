# EOT Platform Distribution Guide

This guide describes the publication requirements. It does not mean that installers have already been built or uploaded.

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

The native app icon must use the exact original square black-background silver-and-purple EOT emblem artwork supplied by the project owner. Do not redraw, regenerate, stylize, add text, substitute the logo, or use the horizontal wordmark as a replacement. Verify the icon is embedded in each actual native package before marking that platform ready.
