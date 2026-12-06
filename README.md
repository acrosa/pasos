# Pasos

A small iOS step counter that does one job: show today's steps at a glance, in the app, on the Home Screen and on the Lock Screen.

- **Today**: a segmented gauge against your daily goal, with distance, active energy and heart rate, steps by hour, the last seven days, and the route of today's recorded walk on Apple Maps.
- **Widgets**: small, medium and large Home Screen widgets, plus circular, rectangular and inline Lock Screen widgets.
- **Read only**: data comes from Apple Health and the iPhone's step counter. Nothing leaves the device.

## Build

Requires Xcode 16 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig   # set your team id and bundle prefix
xcodegen generate
open Pasos.xcodeproj
```

`Config/Local.xcconfig` is git-ignored. The bundle ids and the App Group (`group.<prefix>.pasos`) are derived from `BUNDLE_PREFIX`. HealthKit and App Groups need a paid developer team.

## Layout grid

Every screen sits on a 6-column grid at a 40 pt content margin (cards at 16 pt) with an 8 pt baseline rhythm. In debug builds, shake the device to overlay it with [GridKit](https://github.com/acrosa/GridKit); the grid is defined in `Pasos/grid.json`.

## Launch flags (debug)

| Flag | Shows |
|---|---|
| `-demo` | Sample data, no Health access needed |
| `-demo -path` | The route screen |
| `-demo -goal` | The goal sheet |
| `-demo -widgets` | Every widget layout at its real size |

## Notes

- The route comes from walking, running or hiking workouts recorded today. The app does not track location itself.
- Health cannot be read while the phone is locked, so widgets fall back to the last saved day, topped up from the iPhone's step counter.
- Typeface: [Figtree](https://github.com/erikdkennedy/figtree), SIL Open Font License (`Pasos/Fonts/OFL.txt`).
