# EOT Native Apps — Local Installation and Store Signing Guide

This guide covers the four Flutter-native builds. The current debug packages are for testing and are not production-signed releases.

## Android — installing the APK

The universal debug APK includes native libraries for ARM64, ARMv7 and x86_64. If Android reports a native-library/ABI problem, use the matching split APK from the next ABI-split build.

1. On the phone, check **Settings → About phone** and confirm the Android version. For a direct ABI check from a computer with Android Platform Tools:
   ```bash
   adb devices
   adb shell getprop ro.product.cpu.abilist
   ```
2. Choose the corresponding APK:
   - `arm64-v8a`: most modern Android phones.
   - `armeabi-v7a`: older 32-bit ARM phones.
   - `x86_64`: 64-bit Android emulators.
   - `universal`: fallback package containing all supported ABIs.
3. Install with ADB (keeps app data when the signing certificate matches):
   ```bash
   adb install -r EOT-Android-0.1.0-arm64-v8a-debug.apk
   ```
4. If install succeeds but launch reports a missing library, collect the real linker/package error:
   ```bash
   adb logcat -c
   adb shell monkey -p in.eventsontrack.app 1
   adb logcat -d -s AndroidRuntime linker NativeLoader flutter
   ```
   Do not uninstall the previous app as the first troubleshooting step; uninstalling removes device-only Saved/followed/cache data. If Android reports a signature mismatch, back up anything local before uninstalling the old debug build.

## iOS — free Apple account, on your own iPhone

The unsigned iOS ZIP is not directly installable on an iPhone. It must be signed with an Apple provisioning profile and a development certificate.

**Free Personal Team route (no annual membership):**
1. Use a Mac with a current Xcode installation. Install Xcode from the Mac App Store and open it once to accept its licence and install components.
2. On the Mac, download the source from the `native-auth-bridge` branch and open `native-client/ios/Runner.xcworkspace` in Xcode.
3. In Xcode, open **Settings → Accounts**, sign in with the Apple Account, then let Xcode create the Personal Team.
4. Select the **Runner** project and **Runner** target → **Signing & Capabilities**. Enable **Automatically manage signing** and choose the Personal Team. Keep the EOT bundle identifier if Xcode accepts it; otherwise use an available unique development bundle ID and use that consistently for the local test build.
5. Connect the iPhone by USB, unlock it, trust the Mac, select that iPhone as the Xcode run destination, then choose **Run**.
6. The free Personal Team is for personal device testing only. Apple currently limits it to up to 10 App IDs and 3 registered devices; app IDs, devices and provisioning profiles expire after 7 days, so the app must be rebuilt/reinstalled periodically.

A free Apple account does **not** provide TestFlight or App Store distribution. Those distribution services require Apple Developer Program membership (currently USD $99/year, regional pricing may vary). Keep the Apple ID password and verification codes out of GitHub and chat.

## macOS — testing the app on your own Mac

1. Download the app package matching your Mac: Apple Silicon (ARM64) or Intel (x86_64). The first build available is ARM64; the separate Intel package is being added.
2. Unzip it; the result is **Events On Track.app**.
3. For a quick test, control-click the app and choose **Open** if macOS shows an unidentified-developer warning. If it is still blocked, use **System Settings → Privacy & Security → Open Anyway** for this specific app. Only bypass the warning for a build you obtained from the EOT project; do not disable Gatekeeper globally.
4. For a repeatable development setup, open `native-client/macos/Runner.xcodeproj` in Xcode, sign in with the free Apple Account, choose the Personal Team under **Signing & Capabilities**, and Run on **My Mac**.

The free Personal Team is a local development/testing route, not a public Mac distribution certificate. App Store distribution and Developer ID signing/notarization for distribution outside the Mac App Store require paid Apple Developer Program membership. Apple explains that Developer ID plus notarization is the expected Gatekeeper-compatible route for apps distributed outside the Mac App Store: https://help.apple.com/xcode/mac/current/en.lproj/dev033e997ca.html

## Windows — direct installation and Microsoft Store

**Use the current installer now:**
1. Download `EOT-Windows-x64-0.1.0-setup.exe`.
2. Run it and complete the installer. It installs for the current Windows user.
3. Windows SmartScreen may warn because this debug installer is not signed with a public code-signing certificate. Confirm the file came from the EOT build artifact before choosing **More info → Run anyway**.
4. Alternatively, extract the app ZIP and run `EventsOnTrack.exe` from the extracted folder; keep the adjacent DLLs and `data` folder together.

**Microsoft Store route:**
- Microsoft now offers free individual Store developer registration in nearly 200 markets. New accounts must complete ID/selfie verification; existing Partner Center developer accounts can sign in directly.
- For a new app, start at https://storedeveloper.microsoft.com, open Partner Center, reserve the EOT app name, and note the exact **Package/Identity Name** and **Publisher** values shown for that reservation.
- For the easiest public Store route, use an MSIX package: Microsoft re-signs and hosts Store MSIX submissions and provides Store-managed updates. The package manifest must match the exact Partner Center identity, so do not guess the Publisher value.
- Microsoft also accepts EXE/MSI installer submissions, but the installer must be hosted at a versioned HTTPS URL, digitally signed by a certificate chaining to Microsoft's Trusted Root Program, and support a silent, offline installation. The current unsigned debug EXE is not yet Store-submission ready.

## What is still not a production release

- All current platform builds are debug builds at version 0.1.0.
- iOS build output is unsigned; it needs Xcode Personal Team signing even for a free-account device test.
- macOS output is not Developer ID signed or notarized.
- Windows direct installer is unsigned. The Microsoft Store MSIX package still needs the app's exact Partner Center identity.
- Android public release still needs the owner's long-lived upload keystore; do not use a CI debug key for Play Store publication.
- Real-device sign-in, saved/followed sync and profile read/write verification must be completed before calling account sync production-verified.
