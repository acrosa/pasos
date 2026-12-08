# Pasos

A small step counter for iPhone, iPhone Duo and iPad that does one job: show today's steps at a glance, in the app, on the Home Screen and on the Lock Screen.

- **Today**: a segmented gauge against your daily goal, with distance, active energy and heart rate, steps by hour, the last seven days, and your latest recorded walk on a 3D Apple map. The camera circles the route until you touch it, and Play walks the route from start to finish.
- **Light and dark**: follows the system appearance.
- **Widgets**: small, medium and large Home Screen widgets, plus circular, rectangular and inline Lock Screen widgets.
- **Read only**: data comes from Apple Health and the iPhone's step counter. Nothing leaves the device.

| Today | Week and path | Path | Walk playback |
|---|---|---|---|
| ![Today](docs/screenshots/today.png) | ![Week and path](docs/screenshots/today-path.png) | ![Path](docs/screenshots/path.png) | ![Walk playback](docs/screenshots/walk.png) |

| Goal | Dark mode | Widgets |
|---|---|---|
| ![Goal](docs/screenshots/goal.png) | ![Today in dark mode](docs/screenshots/today-dark.png) | ![Widget layouts](docs/screenshots/widgets.png) |

### iPad

One narrow page set like a magazine, not a stretched phone screen: at most 704 pt wide, on a 12-column grid with 16 pt gutters and an 8 pt baseline. There are no cards and no rules. The step count is the headline with the gauge as its illustration, and sections are set apart by white space. In landscape the live 3D walk takes the right half of the screen, interactive in place; in portrait the path sits at the foot of the page. In debug builds the GridKit overlay follows the page, so shaking the iPad shows the grid the layout is built on.

![iPad landscape](docs/screenshots/ipad-landscape.png)

| Portrait | With the GridKit overlay | Scrolled to the path |
|---|---|---|
| ![iPad page](docs/screenshots/ipad-today.png) | ![iPad page with grid](docs/screenshots/ipad-grid.png) | ![iPad path](docs/screenshots/ipad-path.png) |

### iPhone Duo

On the outer display the goal, Back and compass buttons join the system's bar down the side, leaving the full height for content. Opened, the inner display works like iPad in landscape: the magazine page on one side of the fold and the live 3D walk on the other, built on `ArrangementView` so each pane keeps to its own side.

| Today | Week and path | Path | Goal |
|---|---|---|---|
| ![Duo today](docs/screenshots/duo-today.png) | ![Duo week](docs/screenshots/duo-week.png) | ![Duo path](docs/screenshots/duo-path.png) | ![Duo goal](docs/screenshots/duo-goal.png) |

Screenshots use the built-in sample data (`-demo`).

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
| `-demo -bottom` | Today scrolled to the path card |
| `-demo -path` | The route screen |
| `-demo -path -play` | The route screen, playing the walk back |
| `-demo -goal` | The goal sheet |
| `-demo -widgets` | Every widget layout at its real size |
| `-demo -grid` | Any screen with the GridKit overlay on |

## Notes

- The path is the most recent walking, running or hiking workout with a route (up to 90 days back). The app does not record location itself; with location access allowed, the map only shows where you are now.
- Health is the only source for totals, so the app, the widgets and the Health app agree. Health cannot be read while the phone is locked; until the next unlock, widgets show the last Health reading plus the steps the iPhone has counted since.
- Typeface: [Figtree](https://github.com/erikdkennedy/figtree), SIL Open Font License (`Pasos/Fonts/OFL.txt`).
