# Corner Time · 角落时钟

**English** | [中文](README.zh-CN.md)

A native macOS menu bar app that shows a clock only in the corner of the display that is running a **native fullscreen** app. Normal desktops stay clean, the app has no Dock icon, and the clock never intercepts mouse clicks. Built with **Swift + SwiftUI + AppKit**.

- Requirements: macOS 13.0 or later
- License: GPL-3.0
- Build: Xcode 15 / Swift 5.9 or later
- No third-party dependencies, no network access at runtime

## Reference

- 官网：https://cornertime.app/zh-CN

## Quick start

```bash
# build a release app bundle and open it
./scripts/build-app.sh
open "build/Corner Time.app"
```

Or build and launch a debug copy with the settings window open:

```bash
./scripts/run.sh
```

## Features

### Fullscreen-only corner clock

The clock is an overlay panel on each connected display. It becomes visible when that display's current Space is a native fullscreen space; normal desktops and merely maximized windows stay hidden. Each display is evaluated independently.

- The panel is a borderless, non-activating panel: it never becomes key or main, never takes focus, and lets every click pass through to the app underneath.
- It joins all Spaces, appears as a fullscreen auxiliary window, is stationary, and stays out of the window cycle.
- Optional "above apps" places it above the menu bar level; otherwise it uses the normal window level.
- Native fullscreen state is resolved per display from the Space type and the fullscreen windows that cover that display, including Split View.

### Menu bar avoidance and hover hiding

- **Hide when the menu bar appears** (top corners): the clock hides when the menu bar is visible and overlaps it, or when the pointer touches the top edge of the screen. It also accounts for menu bar windows that remain on screen in fullscreen.
- **Hide on hover**: the clock fades out when the pointer moves over it, with a small tolerance around the text.
- Hiding and showing use short fade animations, skipped when *Reduce Motion* is enabled.
- On displays with a notch, top-corner placement is measured from the top safe area.

### Time format

Three modes are available in **Time format**:

| Mode | Behavior |
| --- | --- |
| **Follow system** | Reads the date, weekday, 12/24-hour and seconds preferences of the macOS menu bar clock (plus the system-wide 12/24-hour override). Language and time zone follow the system. Changes are picked up automatically while the app runs. |
| **Preset** | Choose 12/24-hour time, show seconds, and one of four date styles: time only, month/day, weekday + month/day, full date + weekday. Date text is localized for the selected language. |
| **Custom** | Any Unicode date format pattern, for example `EEE MMM d HH:mm:ss`. Fixed text can be quoted. An empty pattern falls back to the preset format. |

- **Follow system** aligns the clock with the system clock area in the top-right corner, locks the corner and spacing, and keeps the clock above apps. It is hidden while the menu bar is visible and shown when fullscreen hides the menu bar, matching the system clock's behavior.
- Preset and custom formats refresh every second when the pattern contains seconds or an AM/PM marker, otherwise exactly on the minute boundary.
- Time language can follow the system or be set to Simplified/Traditional Chinese, English, Dutch, French, German, Japanese, Korean, Russian, or Spanish.
- Time zone can follow the system or be chosen from a list of common zones.

### Display and application positions

- Pick a default screen corner for the clock: top-left, top-right, bottom-left, or bottom-right.
- In **Displays**, adjust horizontal and vertical insets per display (0–160 pt). Displays are identified by UUID, so each screen keeps its own preferences across disconnects and reconnects.
- Add **per-application positions**: choose an app and give it its own corner and insets on that display. The same app can have different positions on different displays.
- When several apps share a fullscreen display (Split View), the focused app's position is used; otherwise the frontmost fullscreen window on that display decides.
- Apps without an override use the display's default position. "Restore default position for this app" removes the override.

### Fullscreen app exclusions

- Add any number of apps to the exclusion list; entries are stored by bundle identifier and shown with their icons and identifiers.
- When an excluded app is fullscreen on a display, the clock is hidden on that display only.
- In Split View, if any app on that display is excluded, the clock is hidden there.
- Removing an entry restores the clock immediately.

### Appearance

- **Font family**: SF Pro, SF Mono, or SF Rounded. In preset/custom modes you can also search all installed font families and pick a specific face. Missing fonts fall back to the selected SF font. Font size is adjustable from 10 to 48 pt; weight is available separately for the SF families.
- **Text color**: a full color picker plus four presets (white, black, mint, amber).
- **Opacity**: 20%–100%.
- **Text shadow**: toggle, color, strength, blur radius (0–20 pt), and horizontal/vertical offset (±20 pt). The shadow applies to the text only and can be combined with a background. The panel reserves extra space for the shadow and clips overflow at screen edges, so the text never shifts while you tune the shadow.
- **Background per display**: enable a rounded background for one display, choose its color including alpha, or restore the default color. The default is 82% white when the text preset is black, and 55% black otherwise.

### Menu bar and window behavior

- A single menu bar icon shows the state: dimmed while the clock is paused, still clickable.
- The menu provides quick toggles for showing the clock, placing it above apps, time format mode, the default corner, settings, and quit.
- Clicking the icon opens settings, or use `⌘,`. The settings window supports `⌘W`, `⌘Q`, and standard text editing shortcuts.
- Closing the settings window releases it; the clock keeps running. Reopening the app or clicking the icon brings settings back.
- Launching a second copy activates the existing instance and shows its settings instead of creating another menu bar icon.
- When started automatically at login, the settings window is not opened. `--settings` forces it open on launch.

### Login item

- "Launch at login" uses `SMAppService` and must run from a built `.app` bundle.
- Registration errors and the "requires approval" state are shown in settings, with a button that opens the macOS login items settings.

### Preferences

- All preferences are stored in `UserDefaults` under `clock.preferences.v1` as JSON and restored on launch.
- Values are validated and clamped on load and save (font size, opacity, insets, colors, shadow, duplicate exclusions).
- "Restore default settings" resets clock display, format, style, and display preferences; the login item setting is left unchanged.

## Build

### Requirements

- macOS 13.0+
- Xcode 15 or later, or the Swift 5.9+ toolchain with the macOS SDK

### Commands

```bash
# compile the package (debug)
swift build

# compile the package (release)
swift build -c release

# run the unit tests
swift test
```

### Build an app bundle

```bash
./scripts/build-app.sh [release|debug] [output.app]
```

Defaults to a release build at `build/Corner Time.app`. The script:

1. runs `swift build` for the chosen configuration;
2. copies the executable and `Resources/Info.plist` into the bundle;
3. generates `AppIcon.icns` from `Resources/AppIcon.png` via `scripts/make-icon.swift` and `iconutil`;
4. copies the menu bar `StatusIcon.png`;
5. ad-hoc signs the bundle (`codesign --force --sign -`).

Set `CORNER_TIME_BUNDLE_IDENTIFIER` to override the bundle identifier, for example to build an isolated copy for testing.

```bash
CORNER_TIME_BUNDLE_IDENTIFIER=local.cornertime.test ./scripts/build-app.sh debug "build/Corner Time Test.app"
```

### Build and launch

```bash
./scripts/run.sh [release|debug]
```

Builds the app bundle (debug by default) and opens it with `--settings`.

### Build an installer package

```bash
./scripts/build-pkg.sh [output.pkg]
```

Builds a release app, stages it at `/Applications/Corner Time.app`, and produces `build/Corner-Time-<version>-<arch>.pkg`. The package is limited to the app's minimum macOS version and the architectures of the built binary, fixes the install location, and disables bundle relocation. The package is not signed with a Developer ID Installer certificate or notarized.

### Run the app self-check

```bash
./scripts/check-app.sh [output-directory] [--fullscreen]
```

Runs `swift test`, builds a debug bundle with an isolated bundle identifier, and launches it with `--self-check`. The app verifies window setup, click-through behavior, display panels, menu bar behavior, and preference round-tripping, then writes `report.json` and captures into the output directory (default `build/check-app`). With `--fullscreen`, the check additionally runs in a regular activation policy for fullscreen verification.

### Open in Xcode

```bash
open Package.swift
```

The package has two targets: `CornerTimeCore` (platform-independent logic and preferences) and `CornerTime` (the AppKit/SwiftUI app).

## Project structure

| Path | Contents |
| --- | --- |
| `Sources/CornerTimeCore/ClockPreferences.swift` | Preference model, format resolution, locale/time zone, validation |
| `Sources/CornerTimeCore/ClockFormatter.swift` | Date formatting and tick scheduling |
| `Sources/CornerTimeCore/ClockPlacement.swift` | Corner and system-clock frame calculation |
| `Sources/CornerTimeCore/ClockVisibility.swift` | Fullscreen, exclusion, menu bar, and hover hiding rules |
| `Sources/CornerTimeCore/SystemClockSettings.swift` | Reads the macOS menu bar clock settings |
| `Sources/CornerTime/AppDelegate.swift` | App lifecycle, status item, menu, settings window |
| `Sources/CornerTime/ClockStore.swift` | Observable state, timers, persistence, login item |
| `Sources/CornerTime/OverlayController.swift` | Per-display overlay panels, placement, visibility |
| `Sources/CornerTime/FullScreenMonitor.swift` | Per-display fullscreen state and frontmost app detection |
| `Sources/CornerTime/SettingsView.swift` | Four-page settings UI with live preview |
| `Sources/CornerTime/ClockFace.swift` | Clock rendering (text, color, shadow, background) |
| `Sources/CornerTime/InstalledFontPicker.swift` | Installed font family and face picker |
| `Tests/CornerTimeCoreTests` | Tests for placement, visibility, formatting, appearance, preferences |
| `scripts/` | Build, packaging, launch, and self-check scripts |
| `Resources/` | Info.plist, app icon sources, menu bar icon |

## License

Copyright (c) 2026 wanghu.

This project is licensed under the GNU General Public License v3.0 (GPL-3.0-only). See [LICENSE](LICENSE). The app icons and design assets under `design/` are covered by the same license.

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

## Notes and limitations

- The app is ad-hoc signed, not notarized. macOS may ask for confirmation the first time it is opened. For distribution, sign with a Developer ID and notarize.
- Builds are single-architecture (the architecture of the machine or `swift build --arch` selection). Build separately on Apple silicon and Intel to ship both, or pass matching `--arch` flags.
- The clock is intentionally invisible on normal desktops and only appears in native fullscreen spaces.
- In **Follow system** mode, position and "above apps" are controlled by the system-clock alignment and cannot be adjusted.
- Login-at-startup requires running the built `.app`, not the executable from `.build`.
