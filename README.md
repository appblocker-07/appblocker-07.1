# FocusGuard

A Flutter focus companion and app blocker built on a **Liquid Glass** design
system: every surface is translucent glass floating over a dark canvas with
drifting blue, purple and pink blobs.

- **Home** — a greeting pill, one big circular liquid-glass focus button
  (tap to start, "Tap to Stop" while a session runs), the `00:00:00` session
  clock in a glass card, the Pomodoro strip (**50 min focus / 10 min break**,
  glass countdown + progress track, auto switch, break pauses blocking),
  Study / Work / Sleep pills, and today's focus minutes and blocked attempts.
- **Blocklist** — a glass search field, one glass card per app with its own
  glass switch (ON = blocked whenever Focus runs), and an inline glass form
  for adding a custom app. Long-press a card to remove it.
- **Profiles** — Study, Work and Sleep as three glass cards, each carrying its
  own blocklist and icon. Tapping a card selects it and lights the card up
  with a blue glow border; "Manage blocklist" opens a glass sheet where every
  app can be switched in or out of that profile.
- **Stats** — today's focus time and blocked attempts, the day streak, the
  seven-day bar chart inside a glass card, the most-blocked app, a category
  breakdown and the heaviest day — all read from the Hive history.
- **Settings** — glass switches for strict mode, emergency unlock, auto start
  and notifications, an **emergency delay** selector (1 / 2 / 5 / 10 min,
  pushed to the native walls), the Pomodoro focus length, protection, the
  weekly digest, a 4-digit uninstall PIN and a guarded reset. Everything is
  saved in Hive as you touch it.
- **Android blocking** — while Focus Mode runs, an accessibility service
  watches the foreground app and raises a fullscreen glass wall
  (*"Focus Mode ON Hai"*) with a **Wapas Jao** button and an **Emergency
  Unlock** that waits for the delay chosen in Settings (2 minutes out of the
  box). *Settings › Permissions & access* walks through the four system
  permissions it needs.
- **Windows blocking** — a small C# helper polls the foreground window once a
  second and minimises any blocked `.exe`; FocusGuard then paints the same
  glass wall in Flutter, with the same **Wapas Jao** and two-minute
  **Emergency Unlock**. The permission screen switches to its Windows rows
  (admin, background service, auto-start) and never mixes them with Android's.

State is stored locally with **Hive** (no code generation, no cloud), and the
whole app reads from a single `ChangeNotifier` through an `InheritedNotifier`.
Two boxes hold everything:

| Box                    | Keys                                                                                                              |
| ---------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `focus_guard_data`     | `blocked_apps`, `profiles`, `history` (all JSON)                                                                   |
| `focus_guard_settings` | `protection_enabled`, `strict_mode`, `emergency_unlock`, `emergency_unlock_minutes`, `auto_start`, `notifications_enabled`, `weekly_digest`, `focus_session_minutes`, `active_profile`, `uninstall_pin` |
The focus session itself is transient: `FocusController` keeps it in
`ValueNotifier`s, and only the minutes of the focus half are written into
today's history, when the session is stopped — no backend, nothing to sync.

## Pomodoro & stats

`FocusController` runs the cycle: `focus` (50 minutes, or whatever
*Settings › Pomodoro focus* says) then `breakTime` (10 minutes), switching on
its own and keeping the session clock running across the switch. `elapsed`
counts everything, `focusElapsed` counts only the focus half, and the history
records `focusElapsed`, so a 50/10 cycle never credits break time as focus.
Skipping a phase from Home goes through the same `advancePhase()` the ticker
uses.

`BlockingSync.enabled` is `session running && protection on && !isBreak`, so
**the break half genuinely unblocks every app** on both platforms — the native
side simply receives `enabled: false` and stops holding anything back.

The Stats screen is a view over the same Hive history: `focusMinutesToday`,
`blockedToday`, `streakDays`, the seven-day `history` that feeds `WeeklyBars`,
`topBlockedApps.first` for *most blocked app* and `categoryBreakdown` for the
per-category bars. Nothing there is a separate store.

## The design system (`lib/theme/`)

| Token                  | Value                                     |
| ---------------------- | ----------------------------------------- |
| Card fill              | white @ 15% (`#26FFFFFF`)                 |
| Card border            | 1px white @ 35% (`#59FFFFFF`)             |
| Backdrop blur          | `sigma 20`                                |
| Corner radius          | 28                                        |
| Inner shadow           | `#40000000`, blurred 14                   |
| Specular highlight     | top-edge catch light + soft sheen         |
| Type                   | SF Pro stack, white, tight tracking       |
| Display heading        | 40 / w800 / -1.4 letterSpacing            |

Reusable widgets:

- `GlassCard` — blurred, translucent card with hairline border, inner shadow
  and a specular highlight along the top edge (`lib/theme/glass_card.dart`).
- `GlassButton` — the same glass, with a `SpringSimulation` on press: it dips
  to `0.95` scale and springs back with a small overshoot, plus a light
  `HapticFeedback` tap on Android (`lib/utils/haptics.dart`).
- `GlassToggle`, `GlassPill` and the bottom navigation share that haptic
  vocabulary; tabs fade and lift in over 280 ms instead of snapping, and every
  pushed route uses `GlassPageTransitionsBuilder` (a 3.5% lift plus a fade)
  rather than Material's zoom.
- `GlassBottomNav` — a floating pill tab bar built on
  `cupertino_liquid_glass`'s `CupertinoLiquidGlass` (backdrop blur, rim
  refraction, specular gradient, glow) with a spring selector that slides
  between destinations.
- `GlassPill` — small frosted chips built with the `glass` package's
  `asGlass()` extension and its `LiquidGlass.regular` refraction preset.
- `GlassTextField` — a bare `TextField` (`InputBorder.none`) sitting inside a
  `GlassSurface`; the hairline warms to the accent while the field has focus.
  Used by the blocklist search, the add-app form and the PIN field.
- `GlassCard` also takes `strokeColor`, `strokeWidth` and an optional
  `glowColor`, which is how a selected profile card gets its blue halo.
- `GlassSurface` — the glass primitive every other surface composes.
- `AnimatedGlassBackground` — the dark gradient plus four drifting radial
  blobs that give the blur something to refract. Its `vibrancy` (0 → 1) makes
  the blobs swell and brighten, and the shell raises it while a focus session
  is running; the change is tweened over 900ms.

There are no opaque card colors anywhere: if a surface sits on the background,
it is a `GlassCard` / `GlassSurface`.

## Project layout

```
lib/
  main.dart                 # bootstrap: Hive, liquid-glass shader, system chrome
  app.dart                  # MaterialApp + bottom navigation (5 tabs)
  data/                     # models (app, stat, profile), seed data, Hive repository
  state/                    # AppState (ChangeNotifier) + AppScope (InheritedNotifier)
                            #   + FocusController (ValueNotifier session state)
  theme/                    # design system: colors, type, theme, glass widgets,
                            #   and the shared fade-and-lift page transitions
  screens/                  # the five tabs + the pushed permissions screen
  services/                 # Android channel, Windows file bridge, Hive → native sync
  widgets/                  # headers, bars, app glyph, the Windows focus wall
  utils/                    # date / duration formatting, Android-only haptics
android/
  app/src/main/kotlin/com/focusguard/focus_guard/
    MainActivity.kt              # attaches the method channel
    BlockingChannel.kt           # focusguard/blocking channel + settings intents
    BlockingStore.kt             # SharedPreferences mirror of Focus Mode + blocklist
    FocusAccessibilityService.kt # 1s foreground poll + TYPE_WINDOW_STATE_CHANGED
    FocusOverlayActivity.kt      # the fullscreen glass wall
  app/src/main/res/          # glass drawables, overlay layout, strings, icons
windows/
  blocker/                  # C# helper: foreground poll, ShowWindow, heartbeat
    Program.cs                   # entry point, one-second loop, single instance
    ForegroundWatcher.cs         # GetForegroundWindow → exe → minimise
    BlockerState.cs              # state/event/heartbeat records + JSON helpers
    BlockerPaths.cs              # %LOCALAPPDATA%\FocusGuard\blocker
    Win32.cs                     # user32 P/Invokes
    Elevation.cs                 # TokenElevation check
    AutoStart.cs                 # HKCU Run key via reg.exe
test/
  models_test.dart          # JSON round-trips, seeds, formatters, Pomodoro phases
```

## Build & run

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # debug build on a connected device / desktop
```

### Android APK

```bash
# debug, installable on any device with USB debugging on
flutter build apk --debug

# release, one APK per ABI (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --release --split-per-abi

# or one fat APK
flutter build apk --release
```

The output lands in `build/app/outputs/flutter-apk/`. A release build needs a
signing config: create `android/key.properties` (that file, `*.jks` and
`*.keystore` are already git-ignored) and point `android/app/build.gradle.kts`
at it before shipping, or run `flutter build appbundle --release` for Play.
`android/` is a real Gradle project — Kotlin 2.1.0, AGP 8.7.3, Gradle 8.12,
`compileSdk`/`targetSdk` from `flutter.*` — and the Gradle wrapper jar plus
`gradlew` are generated by the Flutter tool on the first build.

### Windows EXE

```bash
flutter create --platforms=windows .          # once: generates windows/runner
powershell -ExecutionPolicy Bypass -File windows/blocker/build.ps1
flutter build windows --release
```

`flutter create` only adds the runner and leaves `windows/blocker/` alone. The
second command publishes `windows/blocker/dist/FocusGuardBlocker.exe`; copy it
next to `focus_guard.exe` in `build/windows/x64/runner/Release/` (or into a
`blocker\` folder beside it) so the shipped app finds the helper without any
environment variable. `%FOCUSGUARD_BLOCKER%` overrides the lookup if you want
it somewhere else.

### Permissions needed

| Platform | Row | What to do |
| -------- | --- | ---------- |
| Android | Accessibility | Settings → Accessibility → **FocusGuard blocker** → On |
| Android | Usage access | Settings → Special access → Usage access → FocusGuard |
| Android | Display over other apps | Settings → Special app access → Display over other apps |
| Android | Notifications | Allow notifications (Android 13+ asks once) |
| Windows | Admin Permission | optional; relaunches the helper through UAC so it can minimise elevated apps |
| Windows | Background Service | starts `FocusGuardBlocker.exe`; green while its heartbeat is under 5 s old |
| Windows | Auto-start on Boot | writes `HKCU\…\Run` → `FocusGuardBlocker` |

All of it is one screen in the app: **Settings → Native blocking →
Permissions & access**, with a glass row per permission and an *Enable* button
that opens the right system page (or, on Windows, starts the helper).

### Running the blocker service

- **Android** — nothing to start by hand. Enabling the accessibility service in
  the system list starts `FocusAccessibilityService`; it posts its foreground
  notification and begins watching. Flutter only pushes the state
  (`enabled`, packages, emergency delay) over the method channel.
- **Windows** — `FocusGuardBlocker.exe` (the built helper) or
  `FocusGuardBlocker.exe --install-autostart` for the Run key. The app starts
  it by itself the first time a session begins, and *Background Service* on the
  permission screen starts or reports it. It is a plain user process, not a
  Windows service, so it sees exactly the session it needs to.

Requirements:

- Flutter 3.32 or newer (Dart 3.8+); `cupertino_liquid_glass` requires it.
  The Android CI job pins **3.32.8**, because current stable demands Gradle
  9.3.1+ and `android/` is on the Gradle 8.12 / AGP 8.7.3 / KGP 2.1.0
  generation; raise the pin only together with those versions. The Windows and
  Linux jobs follow stable, which is what knows the newest Visual Studio.
- `glass` 3.x needs Flutter 3.29+.
- Android: `minSdk` from `flutter.minSdkVersion` (24+); the backdrop blur in
  the wall needs Android 12 (API 31) and degrades to a plain dim below that.
- Windows: .NET 8 SDK to publish the helper, and the .NET 8 desktop runtime on
  any machine that only gets the framework-dependent build.
- iOS/macOS/Linux/web: generate the shell if you want it
  (`flutter create --platforms=ios .`); every blocking call is a no-op there.

The liquid-glass refraction uses a fragment shader, so it looks best with the
Impeller renderer (the default on iOS and Android). On renderers without shader
support the glass falls back to blur + tint, which still reads as glass.

### Release files from CI (GitHub Actions)

`.github/workflows/build.yml` builds all three release files: on every push to
`main`, and by hand from the **Actions** tab.

1. Open the repository on GitHub and click the **Actions** tab.
2. Pick **Build release files** in the left sidebar.
3. Open the run you want — a green tick means all three jobs passed. (To start
   one yourself: **Run workflow → Run workflow**, i.e. `workflow_dispatch`.)
4. Scroll to **Artifacts** at the bottom of the run summary and download:

| Artifact                    | What is inside |
| --------------------------- | -------------- |
| `FocusGuard-Android`        | `app-release.apk` — signed with the debug key, installs as is |
| `FocusGuard-Windows`        | `FocusGuard-Windows-x64.zip` — the whole Release folder, with `FocusGuardBlocker.exe` already copied beside `focus_guard.exe` |
| `FocusGuard-Linux-AppImage` | `FocusGuard-Linux-x86_64.AppImage` — `chmod +x` it and run |

Artifacts are zip downloads that expire after 30 days, so keep a copy if you
want to hand one out later. The same files can be pulled from a terminal:

```bash
gh run list --workflow build.yml
gh run download <run-id> --name FocusGuard-Android
gh run download <run-id> --name FocusGuard-Windows
gh run download <run-id> --name FocusGuard-Linux-AppImage
```

The Windows and Linux jobs generate their platform runner folders
(`flutter create --platforms=...`, in a scratch project, copied in) because
`windows/runner` and `linux/` are produced by the Flutter tool rather than
checked in; `lib/`, `android/` and `windows/blocker/` are used exactly as
committed. Nothing in the workflow signs or publishes anything — it only
builds and uploads.

## Android blocking

Hive stays the single source of truth on the Dart side. The accessibility
service runs in another process, so it never opens Hive; instead
`BlockingSync` (`lib/services/blocking_sync.dart`) listens to `AppState` and
`FocusController` and pushes the *effective* blocklist — apps that are
switched on, part of the active profile and carry a real Android package —
over a `MethodChannel` whenever anything changes:

```text
channel  focusguard/blocking
methods  isSupported, checkPermissions,
         syncBlocking({enabled, packages}), openAccessibilitySettings,
         openUsageAccessSettings, openOverlaySettings, openNotificationSettings
reply    checkPermissions → {accessibility, usageAccess, overlay, notifications}
```

`BlockingStore` mirrors that payload into SharedPreferences
(`focus_guard_blocking`: `focus_enabled`, `blocked_packages`,
`emergency_unlock_until`), which is what the service reads. The service polls
`UsageStatsManager` once a second, also listens for
`TYPE_WINDOW_STATE_CHANGED`, ignores its own package, debounces repeats for
1.5s and starts `FocusOverlayActivity` with
`NEW_TASK | CLEAR_TOP | SINGLE_TOP` when the foreground package is blocked and
Focus Mode is on. The activity renders the same glass language as the app:
blurred backdrop (`setBackgroundBlurRadius`, API 31+), one centred
`glass_card` drawable, *"Focus Mode ON Hai"*, the glass **Wapas Jao** button
and the **Emergency Unlock (2 min wait)** button, which counts down the delay
from `emergency_wait_minutes` in SharedPreferences (2 minutes by default, set
under *Settings › Emergency delay*) and then unlocks for five. It finishes itself when Focus Mode is
turned off or the unlock is active. A foreground service notification
(`focus_guard_blocker`, id 4801) keeps the watcher alive.

Permissions, all four required:

| Row        | System screen              | Needed for                          |
| ---------- | -------------------------- | ----------------------------------- |
| Accessibility | Accessibility → FocusGuard | seeing which app came to the front |
| Usage access  | Special access → Usage     | confirming the foreground app       |
| Overlay       | Display over other apps    | raising the wall on top of the app  |
| Notifications | App notifications          | keeping the foreground service live  |

`lib/screens/permissions_screen.dart` shows one glass card per row with an
*Enable* glass button, a granted pill, an "n of 4 granted" chip and a manual
refresh; it re-checks whenever the app resumes, so returning from a system
screen updates it. The screen is reached from *Settings → Permissions &
access*, so the five tabs are untouched.

Caveats worth knowing:

- Only apps with a `packageName` can be blocked. The seeded apps all carry
  their store ids, and the add-app form has an optional *Android package*
  field; an entry without one is still counted and listed, just never
  enforced.
- The service is not marked `android:isAccessibilityTool`, because it is not
  an accessibility aid. On Android 13+ sideloaded builds may need
  *Allow restricted settings* before the accessibility switch stays on, and
  Play would require a declared, user-facing purpose.
- The blocker is native-only; on iOS/desktop/web `BlockingBridge` returns
  empty permissions and every call is a no-op. The Windows bridge is the one
  file that imports `dart:io`, so the project targets Android and Windows;
  a web build would need the usual conditional-import stub.
- On Windows only entries with a `windowsExecutable` can be enforced, the same
  way only entries with a `packageName` can be enforced on Android. The seeds
  carry `Instagram.exe`, `WhatsApp.exe`, `TikTok.exe` and `chrome.exe`; the
  add-app form has a field for anything else.
- The Windows wall always offers the emergency unlock, matching the Android
  overlay; both read the same delay (`emergency_unlock_minutes` in Hive, 2
  minutes out of the box) and both unlock for five minutes.
- *Settings › Pomodoro focus* sets the focus half of the cycle (50 minutes by
  default) and *Settings › Emergency delay* the wait; a break is always 10
  minutes and always pauses blocking.
- The SharedPreferences mirror deliberately outlives the Flutter process, so
  a session that is killed (or swiped away) keeps holding apps back until the
  app is reopened and Focus Mode is pushed as off — or until the wall's
  emergency unlock is used. That is the point of a blocker, but it does mean
  the wall is the first thing a force-stopping user sees.

## Windows blocking

Same idea as Android, without a plugin: Flutter and the helper share three
JSON files in `%LOCALAPPDATA%\FocusGuard\blocker`, so there is no port to
open, no socket to reconnect and no new package on either side.

| File             | Written by | Read by | Contents |
| ---------------- | ---------- | ------- | -------- |
| `state.json`     | Flutter    | helper  | `enabled`, `blocked` (exe names), `emergencyUnlockUntil`, `flutterPid` |
| `events.log`     | helper     | Flutter | `{"type":"blocked","exe":"chrome.exe","pid":9988,"at":…}` per line |
| `heartbeat.json` | helper     | Flutter | `pid`, `elevated`, `startedAt`, `aliveAt`, `foreground` |

`BlockingSync` computes the payload once — `enabled` is *session running &&
protection on*, `blocked` is the active profile's blocklist filtered to entries
that carry a Windows executable — and hands it to both bridges; each no-ops on
the other platform. `BlockingBridgeWindows` (`lib/services/blocking_bridge_windows.dart`)
writes the state file, tails `events.log` every 500 ms and exposes the
heartbeat as `WindowsBlockerStatus` plus a `ValueNotifier<bool> active`.

The helper (`windows/blocker/`, .NET 8, no NuGet packages) reads the state,
calls `GetForegroundWindow` then `GetWindowThreadProcessId` to get the exe
behind the window in front, skips its own process and Flutter's, and when the
exe is blocked and no emergency window is open it calls
`ShowWindow(hwnd, SW_MINIMIZE)`, appends an event and brings the Flutter window
forward (`SetWindowPos` topmost + `SetForegroundWindow`). A foreground poll,
not a hook, so there is nothing to install and nothing to uninstall.

Flutter reacts to the event by showing `FocusWall`
(`lib/widgets/focus_wall.dart`) above the whole shell: the backdrop is blurred
with a `BackdropFilter`, a dark scrim and an accent glow sit on top, and the
message is the same `GlassCard` as everywhere else — *"Focus Mode ON Hai"*,
**Wapas Jao**, and **Emergency Unlock (2 min wait)** (the number follows the
Settings delay), which counts down and then opens a five minute window
(written as `emergencyUnlockUntil`, which the helper honours). Escape works
like the back button.

Permissions, on Windows, are three rows and replace — never mix with — the
Android four:

| Row                | What it does                                            |
| ------------------ | ------------------------------------------------------- |
| Admin Permission   | relaunches the helper through UAC, so it can also minimise apps started as administrator |
| Background Service | starts the helper; the row is green while its heartbeat is fresh |
| Auto-start on Boot | writes `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` → `FocusGuardBlocker` |

## Packages

| Package                  | Used for                                            |
| ------------------------ | --------------------------------------------------- |
| `cupertino_liquid_glass` | the floating liquid-glass bottom navigation pill    |
| `glass`                  | `asGlass()` chips and `LiquidGlass.precache()`      |
| `hive`                   | local key-value storage for the blocklist/profiles  |
| `hive_flutter`           | app-documents directory setup (`Hive.initFlutter`)  |

## Notes

- The blocklist and the weekly history are stored as JSON strings inside a
  `Box<String>`, so there are no generated `TypeAdapter`s to keep in sync.
- The sample blocklist and sample week in `lib/data/seed_data.dart` are only
  used on a fresh install (or after a reset).
- `HomeScreen` owns the pulse around the focus button (a 2.4s controller that
  only runs while a session is live). The ring and glow sit outside the glass,
  so the backdrop blur repaints once per frame instead of once per rebuild.
- The uninstall PIN is stored base64-encoded so it is not readable text in the
  box. That is obfuscation, not encryption: a shipping build should move it to
  the platform keystore. Removing a PIN asks for the current one first.
- A profile only stores app ids, so renaming or deleting an app never leaves a
  dangling duplicate behind — `AppState.removeBlockedApp` prunes every profile,
  and a brand new app joins the active profile immediately.
