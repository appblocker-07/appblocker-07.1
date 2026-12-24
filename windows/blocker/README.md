# FocusGuard Windows blocker

A single .NET 8 console process (`FocusGuardBlocker.exe`) that watches the
foreground window once a second and minimises anything the Flutter app has
blocked. It is the Windows twin of `FocusAccessibilityService` on Android: the
same signal, the same one-second cadence, the same glass wall — except that the
wall is drawn by Flutter instead of a native `Activity`.

There is **no plugin and no port**. Flutter and the helper share three JSON
files in `%LOCALAPPDATA%\FocusGuard\blocker`, which is enough for both
directions and needs nothing else installed.

## The protocol

| File             | Written by | Read by | Contents |
| ---------------- | ---------- | ------- | -------- |
| `state.json`     | Flutter    | helper  | `enabled`, `blocked` (exe names), `emergencyUnlockUntil`, `flutterPid`, `updatedAt` |
| `events.log`     | helper     | Flutter | one JSON object per line: `{"type":"blocked","exe":"chrome.exe","pid":9988,"at":1735…}` |
| `heartbeat.json` | helper     | Flutter | `pid`, `elevated`, `startedAt`, `aliveAt`, `foreground`, `version` |

* `enabled` is `Focus session running && protection on`, computed in
  `lib/services/blocking_sync.dart`.
* `blocked` is the active profile's blocklist filtered to entries that carry a
  Windows executable, lower-cased.
* `emergencyUnlockUntil` is an epoch-ms stamp: while it is in the future the
  helper does not minimise anything, even with `enabled` true.
* `flutterPid` lets the helper bring the Flutter window back to the front
  (and make it topmost) right after it minimises a blocked app, so the glass
  wall is what the user sees.
* A heartbeat older than five seconds means "not running" on the Flutter side.
* `events.log` is trimmed by the helper at 256 KB; Flutter notices the smaller
  file and starts reading from the top again.

Writes are temp-file-plus-rename on both sides, and every failure is swallowed:
a locked or half-written file must never stop the blocker.

## Build

```powershell
powershell -ExecutionPolicy Bypass -File windows/blocker/build.ps1
```

That publishes `windows/blocker/dist/FocusGuardBlocker.exe` (framework
dependent; add `--self-contained true` for a machine without .NET 8). The
Flutter app finds it, in order:

1. `%FOCUSGUARD_BLOCKER%` if that environment variable points at the exe,
2. `FocusGuardBlocker.exe` beside `focus_guard.exe`,
3. `blocker\FocusGuardBlocker.exe` beside `focus_guard.exe`,
4. `windows\blocker\{dist,publish,}\FocusGuardBlocker.exe` walking up from the
   current directory (the `flutter run` case).

For a release build, copy the published exe next to `focus_guard.exe`.

## Auto-start

```powershell
FocusGuardBlocker.exe --install-autostart
FocusGuardBlocker.exe --remove-autostart
```

registers or removes the value `FocusGuardBlocker` under

```
HKCU\Software\Microsoft\Windows\CurrentVersion\Run
```

The helper also does this on request from the Flutter permission screen
(*Auto-start on Boot*), and the same screen reads the key back to show whether
it is set. `HKCU` means no elevation is needed to register it.

## Behaviour

1. Read `state.json` (keeping the previous payload if it is mid-write).
2. `GetForegroundWindow` → `GetWindowThreadProcessId` → the exe name of that
   process (`ProcessName` stays readable for elevated processes, where
   `MainModule` would throw).
3. Skip its own process, the Flutter process and its own exe.
4. If the exe is on the list and no emergency window is open: `ShowWindow(hwnd,
   SW_MINIMIZE)`, append a line to `events.log`, raise the Flutter window.
5. Write a heartbeat, sleep the rest of the second, repeat.

One named mutex (`Local\FocusGuardBlocker`) keeps a second copy from starting,
so the Run key, the Flutter app and a manual launch all converge on a single
watcher. When blocking stops, the helper drops the Flutter window's topmost
flag again.

## Limits worth knowing

* Only the exe name is compared — no window titles, no paths, no screen
  contents.
* `ShowWindow` on another process's window is allowed without elevation for
  same-session windows, but apps started *as administrator* can refuse it; that
  is what the *Admin Permission* row is for.
* Windows may still refuse `SetForegroundWindow` from the background. The
  helper minimises the blocked app first, which is what usually hands the
  foreground back, and sets the Flutter window topmost as a fallback.
* The helper is not a service (no `sc.exe` install, no session 0): it runs as
  the signed-in user, which is exactly the session it needs to see.
