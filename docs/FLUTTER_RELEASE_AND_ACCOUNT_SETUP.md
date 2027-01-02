# EOT Flutter Packaging and Developer-Account Plan

This document describes how the existing Flutter source becomes Android, iOS, macOS and Windows packages. It is separate from Floot's native/mobile/desktop build service.

## Hard constraints

- Do not invoke Floot's native/mobile/desktop build or publish operations for this Flutter packaging process.
- Both Floot native-build units remain reserved.
- The GitHub Actions package workflow supports workflow_dispatch plus a narrowly scoped push trigger. Only changing .github/eot-native-package-trigger.txt on main starts a push build; ordinary app/source pushes and pull requests do not.
- Do not run the package workflow as a test until the owner explicitly asks for actual packages.
- Use the public repository's standard GitHub-hosted runners only. Do not choose larger paid runners.
- Never put signing certificates, keystores, passwords, Apple credentials, or admin keys in source control or chat.

## Source and workflow

Flutter source: native-client/

Branch: native-client-preparation

Build workflow: .github/workflows/package-native-clients.yml

The workflow file is on the repository default branch. It exposes a manual Run workflow button and also accepts a single-purpose build request when .github/eot-native-package-trigger.txt changes on main. Its defaults are source_ref=native-client-preparation, platform=all and build_mode=debug. Each job explicitly checks out that Flutter source ref. It first runs Flutter analysis and tests, then builds the selected platform(s). It uploads each platform's result as a short-lived GitHub Actions artifact (7-day retention), includes SHA-256 checksums and a build-info.txt provenance record. No GitHub Release is created or published automatically.

To run it, only when the owner has asked to make packages:
1. Open GitHub Actions in the repository.
2. Select **Package EOT Flutter apps (manual or explicit build request)**.
3. Keep source_ref set to native-client-preparation unless a reviewed release tag is being packaged.
4. Choose all or one platform.
5. Choose debug for personal testing or release for release preparation.
6. Download the resulting platform artifacts from that Actions run.

Ordinary source pushes cannot create packages. Only the dedicated marker file can request a push-based build; the workflow is also available through the manual Run workflow button.

## Platform outputs and account restrictions

### Android

#### Local command-line build on your own computer

The Flutter Android project can also be built directly from a terminal. This uses the Android SDK and Gradle through Flutter; it does not use Floot.

Prerequisites:
- Flutter stable (the bundled Dart SDK is used).
- JDK 17 or newer.
- Android SDK Command-line Tools, the Android SDK platform required by the installed Flutter stable release, and Android SDK Build-Tools.
- Set `ANDROID_HOME` to the Android SDK directory and make sure `platform-tools` and `cmdline-tools/latest/bin` are on `PATH`.

Verify the toolchain and accept the Android SDK licences:

~~~bash
flutter doctor -v
flutter doctor --android-licenses
~~~

From the repository's Flutter project directory:

~~~bash
cd native-client
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
~~~

The installable test APK is created at:

`native-client/build/app/outputs/flutter-apk/app-debug.apk`

To install it over USB on a connected Android phone (enable Developer options and USB debugging first):

~~~bash
adb devices
adb install -r build/app/outputs/flutter-apk/app-debug.apk
~~~

You can also copy the APK to the phone and open it there, allowing Android to install apps from that file source. The debug APK is for testing, not public release.

For a **signed release**, first create one long-lived owner-controlled keystore and back it up securely. Do this once, not for every build:

~~~bash
keytool -genkeypair -v -keystore android/eot-upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias eot-upload
~~~

Create the local-only file `native-client/android/key.properties` (never commit it) with the following values, replacing the placeholders with the passwords you created:

~~~properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=eot-upload
storeFile=eot-upload-keystore.jks
~~~

Then run:

~~~bash
flutter build apk --release
flutter build appbundle --release
~~~

Release outputs:
- `native-client/build/app/outputs/flutter-apk/app-release.apk`
- `native-client/build/app/outputs/bundle/release/app-release.aab`

Keep the keystore and its passwords private and backed up. Every future Android update must use the same signing identity. A debug APK is suitable for device testing only; it is not the signed production release.

#### Packaging behavior

Debug mode:
- Builds an installable debug-signed APK for device testing.
- No Google Play developer account is needed to sideload an APK.
- This debug APK is not a production release and must not be published as one.

Release mode:
- Builds a signed APK for direct distribution and a signed AAB intended for Google Play submission.
- Requires one long-lived Android upload keystore and four repository Actions secrets:
  - ANDROID_KEYSTORE_BASE64
  - ANDROID_KEY_ALIAS
  - ANDROID_KEY_PASSWORD
  - ANDROID_STORE_PASSWORD
- The exact same keystore must be retained securely for every future update. Losing it can prevent signing updates with the same key unless a separately configured Play App Signing recovery/rotation path applies.
- Direct signed APK distribution does not require a Play Console account.
- Uploading an AAB to Google Play does require a Play Console developer account. Google's current registration page lists a US$25 one-time developer registration fee. No Play account is currently configured, so do not attempt Play upload.

Create a keystore once on a trusted local computer with a current JDK:

~~~bash
keytool -genkeypair -v -keystore eot-upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias eot-upload
~~~

Store the keystore backup offline in at least two secure locations. Convert a copy to Base64 for the GitHub secret:
- macOS/Linux: base64 < eot-upload-keystore.jks | tr -d '\n'
- PowerShell: [Convert]::ToBase64String([IO.File]::ReadAllBytes("eot-upload-keystore.jks"))

Add the Base64 output and alias/passwords only through GitHub repository Settings → Secrets and variables → Actions. Do not paste them into a chat, issue, commit, workflow log or README. Use a password manager and keep an offline encrypted backup.

### iOS

The workflow produces an unsigned iPhone/iPad device .app bundle, zipped as an artifact. It does not create an App Store IPA, TestFlight build or signed distribution package.

The owner's free Apple developer registration:
- Allows Xcode development and testing on the owner's own registered Apple devices using a Personal Team.
- Personal Team provisioning is restricted: App IDs/devices and profiles expire after seven days, so the app must be re-provisioned/reinstalled periodically.
- Does not include TestFlight or App Store distribution.
- Apple currently lists Apple Developer Program membership at US$99 per year for TestFlight/App Store distribution.

For personal-device testing, use a Mac with Xcode, open native-client/ios/Runner.xcworkspace, select the Runner target's Signing & Capabilities, sign in with the Apple Account, choose the Personal Team, keep the bundle identifier unique, connect the iPhone, and run from Xcode. Do not share the resulting development-signed app as a public download. If the owner has no Mac, the unsigned CI artifact cannot be installed on an iPhone until it is signed by Xcode with a valid team/profile.

### macOS

The workflow produces an app ZIP for both modes and a DMG in release mode. Xcode uses ad-hoc signing in this project; neither artifact receives Developer ID distribution signing or notarization.

- It can be compiled on the GitHub-hosted macOS runner; the owner does not need a Mac just to obtain the ad-hoc signed, non-notarized build artifact.
- The free Apple account does not provide Developer ID distribution signing or notarization.
- The DMG is not Developer ID signed or notarized, may trigger Gatekeeper/security warnings and is for controlled testing only; it is not a polished public distribution package.
- For frictionless public download outside the Mac App Store, use a paid Apple Developer Program membership, Developer ID Application signing, hardened runtime and Apple notarization. A Mac App Store release has separate store submission requirements.

### Windows

The workflow produces a complete Windows x64 application-folder ZIP (EXE plus Flutter DLLs and data files) and a per-user Inno Setup installer EXE. The setup installs the full bundle under the user's LocalAppData Programs folder, creates a Start Menu shortcut, offers an optional desktop shortcut, and includes an uninstaller.

- The ZIP can be tested without a Microsoft Store account.
- The Inno Setup EXE is not Authenticode-signed; Windows SmartScreen may show a warning. The workflow does not yet produce an MSIX/MSIXBundle for Microsoft Store submission.
- Microsoft's current Partner Center onboarding says individual and company Store developer registration can be free through the new onboarding route, subject to identity/business verification. Choose the correct account type: an individual account is for non-business publishing; a company account requires the appropriate legal business identity.
- Publishing through Microsoft Store requires a reserved Store app identity and an appropriate MSIX/MSIXBundle submission package. The current workflow does not submit to Partner Center or make a store listing.

## Current version and identifiers

- Flutter package version in pubspec.yaml: 0.1.0+1 (pre-release placeholder; set the agreed launch version before the official release).
- Android application ID: in.eventsontrack.app.
- iOS bundle identifier: in.eventsontrack.app.
- macOS bundle identifier: in.eventsontrack.app.
- Windows executable name: EventsOnTrack.exe.
- The packaging workflow uses the pubspec version and the GitHub Actions run number as build number.

## Backend and release readiness

The Flutter client uses the existing EOT Cloudflare Worker/D1 backend for public event, artist, announcement, banner, archive and leaderboard data. Device-local Saved items/follows remain local until secure audience authentication and self-service API routes are implemented. Personal points/profile synchronization and native FCM/APNs push registration are not complete.

Before calling an official build release-ready:
1. Finish and verify secure account sign-in, self-service profile/points routes and cross-device Saved/follows sync.
2. Configure FCM/APNs only after valid native push credentials and token registration exist.
3. Confirm privacy policy, terms, permission disclosures and platform store metadata.
4. Finalize version/build numbers.
5. Build only after source CI passes.
6. Test install, launch, update and core event flows on real Android, iPhone/iPad, Mac and Windows devices.
7. Inspect the actual embedded EOT logo in every package.
8. Verify signatures, entitlements, minimum OS and architecture.
9. Publish real assets and SHA-256 hashes through the existing EOT release process. Do not fabricate an IPA, APK, EXE, DMG, URL or checksum.

## Current account-cost approach

- Android: direct signed APK, no Play Console account needed.
- iOS: free Personal Team for limited owner-device testing only; App Store/TestFlight are unavailable without Apple Developer Program membership.
- macOS: unsigned local-test build only until Developer ID signing/notarization is available.
- Windows: unsigned ZIP for test distribution; use the already-available Microsoft Partner Center account only after verifying account type, publisher identity and Store app identity.
- Build runners: use standard GitHub-hosted runners for this public repository; check current GitHub artifact-retention/storage quotas before large releases.
- No Floot native build units, paid Floot plan or paid build runner are used by this workflow.
