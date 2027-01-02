# EOT Native App — UI, Animation and Interaction Specification

This specification is for the standalone EOT native apps for Android, iOS, macOS and Windows. It is not a request to wrap the current website. Implement with native-rendered Flutter widgets and platform-adaptive controls; do not use WebView, WKWebView, WebView2, an embedded browser, or HTML/CSS as the app's screen layer.

## Visual direction

Use the established EOT identity:
- Near-black / charcoal surfaces.
- Metallic silver typography and dividers.
- Neon-purple / lavender as the active accent.
- Premium, futuristic, elegant and uncluttered.
- Preserve the exact official EOT logo and supplied artwork; do not redraw or replace it.

Keep the visual hierarchy clear: one main heading, supportive copy, useful search/filter controls, then event cards. Avoid oversized empty poster regions, excessive glow, thick outlines and decorative animation that slows event discovery.

## Reference screenshot issue: bottom navigation

The supplied Android screenshot shows a strong cyan/blue rectangular block behind the **Saved** bottom-navigation item while **Discover** has a purple active pill. The rectangle looks like a stray pressed/focus/selection highlight and is visually inconsistent with the EOT palette. The screenshot alone does not establish which platform layer caused it, so treat the cause as something to diagnose, not an assumed diagnosis.

Required correction:
- The active destination has one consistent EOT-purple indicator and legible active icon/label.
- Inactive destinations use transparent/near-black surfaces and muted silver labels/icons.
- A tap/press must never leave a full cyan/blue rectangular overlay behind a tab.
- Pressed feedback is brief and subtle: a small opacity/scale response or a restrained purple surface tint that returns to rest after release.
- Keyboard/gamepad focus on desktop remains visible and accessible, but uses a restrained purple/silver focus ring rather than the mobile tap highlight.
- The selected tab state is driven by the navigation router, not by a leftover DOM focus state or per-button CSS class.
- No white browser-style focus halo, rectangular tap highlight, text selection, native-browser context menu or scroll-bar artifact should leak into the UI.

## Navigation and control behaviour

Use real native navigation and control state:
- Discover, Saved, Updates and Profile are persistent top-level destinations.
- Switching tabs changes the native route/view without reloading the whole app or blanking the screen.
- Preserve each tab's scroll position and relevant filters when switching away and back.
- Use stable route names and deep links for event detail, artist detail, saved lists, tours and profile.
- Event cards, chips, city selectors, search fields, menus, dialogs, date pickers, profile editors and action sheets must be genuine native-rendered controls.
- Selected filters and toggles use one consistent purple active state. A selected filter must not look like a persistent pressed button.
- Every tappable element has a clear enabled, disabled, loading, pressed, selected and error state.
- Avoid double-submission. Disable a submit action only while its request is in flight, then restore or update its state.
- External ticket links open the system browser or the relevant installed ticketing app via the OS link handler, not an embedded EOT web page.
- Use native share sheets, clipboard and calendar interfaces where the operating system provides them.

## iOS and macOS glass UI treatment

The iOS and macOS interfaces use the supplied frosted-glass reference as a visual treatment, not as a content or layout template. The reference contributes only the smoky translucent capsule appearance, bright rim, soft depth and recessed selected segment; do not copy its labels, text or application content.

- Keep the exact five destinations in this order on both platforms: **Discover, Saved, Achievements, Updates and Profile**. iOS uses a single floating, rounded bottom capsule with five evenly spaced destinations. macOS keeps a desktop left rail, presented inside a tall rounded glass capsule so it fits a Mac window without copying the phone layout.
- Use a smoky translucent graphite / silver surface, a soft background blur, a slim bright silver rim and restrained inner highlights. The selected destination sits in a smaller recessed translucent capsule with clear EOT lavender-purple icon and label emphasis.
- Apply the same glass language selectively to the iOS top status/header bar, refresh control, search field, filter chips, segmented controls and native sheets where it improves clarity. Keep event artwork and information cards readable; do not turn every content card into glass.
- Use real Flutter-rendered controls and state. The glass layer must not intercept input, obscure labels, or create a second navigation layer.
- Respect safe areas and keep all five labels legible on compact iPhones and iPad layouts. iOS keeps the bottom tab bar on iPad rather than switching to the desktop rail.
- Apply the same glass treatment to the macOS top header, refresh action, search fields, filter chips, popup menus and native sheets. The macOS rail uses the same selected-segment material with compact horizontal icon/label rows, while preserving desktop keyboard and pointer use.
- Keep Android and Windows styling unchanged. Do not reproduce any reference-image text, labels or unrelated screen content; the reference contributes only the translucent capsule appearance.
- Preserve contrast, VoiceOver labels, dynamic type, 44 pt touch targets and reduced-transparency / reduced-motion accessibility behaviour. Use a solid accessible fallback when transparency is reduced or unavailable.

## Motion system

Motion should make state changes understandable and make the app feel polished, not ornamental. Use one coherent motion language across Android, iOS, macOS and Windows; reserve richer reflective effects for iOS/macOS glass chrome.

Recommended durations:
- Press feedback: 120–160 ms.
- Small state changes and chips: 160–210 ms.
- Tab transitions and panel changes: 220–270 ms.
- Glass selection travel: 420–480 ms with a restrained ease-out-back spring.
- Event/artist detail transitions: 220–300 ms.
- Glass specular sweep: one subtle 1.2–1.4 second pass on surface entry or selection; never run an endless idle animation.

Motion patterns:
- Use a soft fade + short 8–12 logical-pixel slide + subtle 0.985-to-1.0 scale for page/panel changes.
- Use a restrained 0.985 scale response while a content card is pressed and a 1.008 hover lift on desktop; return smoothly to rest on release/exit.
- Animate the iOS selected capsule horizontally between all five tab destinations and the macOS selected capsule vertically between rail destinations. Do not animate a full rectangular block across the entire navigation.
- On iOS/macOS glass chrome, use a single soft reflective highlight sweep on entry/selection, a slim bright rim, spring-eased selected-segment travel and a scale/fade icon swap. Keep reflections low-opacity and clipped to the glass surface. Keep the glass navigation surface keyed stably so its selected capsule can travel continuously; restart the one-shot sweep on each selection change without leaving a controller ticking at idle.
- Run a one-shot fade + 10px rise + 0.988-to-1 scale on newly inserted event cards; stable event keys ensure live catalogue refreshes do not replay existing cards. Artist tiles, promo banners and tour accordions use the shared 0.985 press / 1.008 desktop-hover response.
- Crossfade event poster images when loaded. Preserve the existing branded poster fallback.
- Do not replay page-entry animations on every small realtime update.
- Do not auto-scroll the user when live records arrive. Show a discreet “New events”/“Updates available” affordance and let the user refresh.
- Keep animation frame work light on older phones and low-power laptops; do not keep background controllers ticking when idle.

Accessibility and system preferences:
- Respect iOS Reduce Motion, Android Remove animations, Windows animation settings and equivalent platform accessibility preferences.
- When reduced motion is enabled, stop the glass reflection sweep, remove scale/slide movement and use immediate or short opacity/colour changes. The glass surface remains fully legible and functional.
- Maintain readable contrast and scalable text.
- Set touch targets to at least 44 pt on iOS and 48 logical dp on Android; provide keyboard focus and shortcut support on macOS/Windows.
- Provide screen-reader labels, semantic roles, focus order and keyboard traversal.
- Do not communicate selected, error or loading states through colour alone.

## Interaction feedback

- Use light haptic feedback only for meaningful confirmations or selection where supported; do not vibrate on every scroll or keystroke.
- Use native keyboard behaviour on desktop and native text-editing behaviour on mobile.
- Show non-blocking toast/snackbar confirmations for Saved, removed from Saved, copied, shared and settings saved.
- Provide an undo action for reversible save/remove operations.
- Show native progress indicators or skeletons during real loading; never freeze the entire screen while fetching a list.
- Keep a clear last-synced indicator and retry action for cloud sync; cached read-only content stays visible when offline.
- On failure, keep the user's current screen and any safe unsent draft data. Explain the failure and provide a retry path.
- Do not use arbitrary blue selection backgrounds or browser-default alert boxes.

## Real-time updates

- A backend invalidation event refreshes the affected data model without resetting the current route, scroll position, filter selection or animation state.
- Update only the affected card/section when safe; otherwise reconcile the feed quietly.
- If a saved event is archived, keep the user's saved reference intact and show a clear archived status rather than silently deleting the user's saved list entry.
- New event and artist data, including tour tags, comes from the shared Cloudflare API contract. UI changes must not introduce a platform-local copy of the catalogue.

## Native platform fit

- iOS: use iOS-style navigation transitions, sheets, keyboard dismissal, safe areas, share sheet and haptic conventions.
- macOS: support window resizing, keyboard navigation, hover states, command shortcuts, native menus and standard window behaviour. Always retain the glass desktop sidebar even when the user narrows the window; resize/scroll the content region rather than replacing the Mac sidebar with a phone-style bottom bar. Use the glass header and glass search/filter/menu surfaces, but keep event content cards readable and avoid heavy blur over large scrolling regions.
- Windows: support resize-aware layouts, keyboard navigation, hover/focus states, system title bar/window controls and native file/link handling.
- Do not force the mobile bottom-navigation layout onto desktop. Use a proper desktop navigation rail/sidebar or adaptive layout while retaining the same EOT visual identity.

## QA acceptance checks

Before authorizing any native build:
1. Tap every bottom tab repeatedly. No cyan rectangle or browser focus artifact remains.
2. Verify selected/pressed/focused states are distinguishable and all return to the correct resting state.
3. Open and close event/artist details, city selectors, filters and dialogs. Confirm transitions are smooth and no web-page reload occurs.
4. Switch tabs and verify scroll/filter state is retained.
5. Test event saving/removal, updates and profile actions with success, failure and offline states.
6. Send realtime updates while a tab is open. Confirm only the relevant data refreshes and the view does not jump.
7. Test system reduced-motion settings, text scaling, keyboard navigation and screen readers.
8. Test actual installed builds on iOS, macOS and Windows. Responsive browser screenshots are not proof of native interaction quality.
9. Confirm no WebView/browser engine hosts the app's interface and no admin credential is shipped in the packages.

## Build protection

These requirements may be designed, reviewed and implemented in source without using a native build. Do not start iOS, macOS, Windows or any test/native build until the owner explicitly authorizes the use of the reserved build allowance.
