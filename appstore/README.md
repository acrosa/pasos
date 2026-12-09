# Pasos 1.0 (1): App Store submission sheet

First submission. App record: https://appstoreconnect.apple.com/apps/6844845294/distribution

Everything below is in the order App Store Connect asks for it. Counts are characters, checked by script.

## Status on App Store Connect (8 December 2026)

Set through the API: build 1.0 (1) uploaded and attached; description, promotional text, keywords, subtitle, support, marketing and privacy policy URLs; category; copyright; content rights; age rating answers (4+); review notes and contact (the team's usual contact); price (free); the iPhone, iPad 13" and iPhone Duo screenshot sets. Not submitted for review.

Still to do on the site:

1. **App Privacy**: answer "Data Not Collected" and publish. Not available through the API.
2. **Availability**: choose the countries and regions.
3. **Header and search artwork**: upload the three files from `appstore/artwork` (optional).
4. Read the page through once, then **Add for Review**.

## App information

| Field | Value |
| --- | --- |
| Name (19/30) | Pasos: Step tracker |
| Subtitle (29/30) | Steps, walks and a daily goal |
| Bundle ID | co.alfajor.pasos |
| SKU | 00003 (as registered) |
| Primary language | English (U.S.) |
| Primary category | Health & Fitness |
| Secondary category | none |
| Content rights | Does not contain, show or access third-party content |
| Age rating | 4+. Every question "None" / "No". No web access, no user-generated content, no messaging, no purchases, no medical or treatment advice. |
| Copyright | 2026 Alfajor LLC |
| Privacy policy URL | https://github.com/acrosa/pasos/blob/main/docs/privacy.md |

## Pricing and availability

Free, all territories. Your call.

## App Privacy

**Data Not Collected.** Answer "No, we do not collect data from this app".

Checked against the code: no network calls, analytics, accounts or third-party SDKs. Health data, the step counter and location are read on the device and never leave it. The privacy manifest (`PrivacyInfo.xcprivacy`, in the app and the widget extension) declares no tracking, no collected data, and UserDefaults with reasons CA92.1 and 1C8F.1 (app group shared with the widgets).

## Version 1.0

**Promotional text (164/170)**

```
See today's steps at a glance, look back over the week, and replay your latest walk on a 3D map. Home Screen and Lock Screen widgets. No account, nothing collected.
```

**Description (1485/4000)**

```
Pasos shows how much you have walked today, and makes it pleasant to look at.

Open it to see your steps against your daily goal, with the distance, the energy you burned and your latest heart rate beside it. Glance at the hours of the day to see when you moved. Tap or drag across the week to compare the last seven days, with your average, your best day and how many goals you met.

REPLAY YOUR WALK
If you record walks, runs or hikes with a route, Pasos draws the latest one on a 3D map that slowly turns around the path. Press play to follow the walk from start to finish, or drag the scrubber to jump to any part of it and see how far along you were.

WIDGETS
Keep your steps on the Home Screen in three sizes, or on the Lock Screen as a small gauge or a line of text. Widgets keep counting while the device is locked.

A GOAL THAT SUITS YOU
Set a daily goal in steps of 500, from a short stroll to a long day out. Pasos shows roughly how far and how long that is.

MADE FOR EVERY SCREEN
On iPhone, a single calm screen. On iPad and the open iPhone Duo, a page set like a magazine with the live 3D walk beside it. Light and dark appearance follow your device.

PRIVATE BY DESIGN
Pasos reads your steps, distance, active energy, heart rate and workout routes from Apple Health, with your permission. It only reads; it never writes. Everything stays on your device. There is no account, no analytics and no advertising, and nothing is collected.

Pasos is free, with nothing to buy.
```

**Keywords (96/100)**

```
pedometer,steps,counter,walking,walk,health,fitness,widget,goal,distance,route,map,activity,hike
```

| Field | Value |
| --- | --- |
| Support URL | https://github.com/acrosa/pasos/blob/main/docs/support.md |
| Marketing URL | https://github.com/acrosa/pasos (optional) |
| What's New | Not asked for on a first version |

## Screenshots

Captured in the simulator from the real app with its sample data (`appstore/screenshots/capture.sh`). All PNG, no alpha.

| Slot | Size | Files, in order |
| --- | --- | --- |
| iPhone 6.3" (Dynamic Island, medium) | 1206 × 2622 | `screenshots/iphone/01-today.png`, `02-walk.png`, `03-week.png`, `04-goal.png`, `05-dark.png` |
| iPad 13" | 2064 × 2752 | `screenshots/ipad-13/01-today.png`, `02-walk.png`, `03-goal.png` |
| iPhone Duo (inner display, on its side) | 2853 × 2007 | `screenshots/duo/01-open-today.png`, `02-open-walk.png`, `03-open-goal.png` |

Captions: "Your steps today, at a glance." · "Replay your walk on a 3D map." · "Look back over the last seven days." · "Set a daily goal that suits you." · "Light or dark, it follows your phone."

The Duo set is the open device, uncaptioned, as captured. The Duo slot is optional until April 2027.

## Header and search artwork (optional)

| Asset | Size | File |
| --- | --- | --- |
| Product page header, 21:9 | 3840 × 1646, PNG | `artwork/header.png` |
| Search results, 3:2 | 3840 × 2560 | `artwork/search.png` |
| Universal, 16:9 | 5244 × 2950, PNG | `artwork/universal.png` |

Direction 3 of the six in `artwork/generated/sheet.png` (painted wooden bars on paper), chosen 2026-12-08. Each file is its own render of that scene, reframed so the bars sit inside the asset's art safe area (checked with the safe area drawn over each), then enlarged 2 to 3 times to the exact size. No text, no alpha.

## Build

Version 1.0, build 1. Archive: `build/Pasos.xcarchive` (Release, checked: version, bundle ID, privacy manifests in app and widget, `ITSAppUsesNonExemptEncryption = false`, sample-data flag and grid overlay compiled out).

To upload from Xcode: Window → Organizer → Pasos → Distribute App → App Store Connect → Upload.

To rebuild:

```sh
xcodegen generate
xcodebuild -project Pasos.xcodeproj -scheme Pasos -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Pasos.xcarchive -allowProvisioningUpdates archive
```

## App Review information

| Field | Value |
| --- | --- |
| Sign-in required | No |
| Contact | *your name, phone and email* |

**Notes (1230/4000)**

```
Pasos is a step counter. There is no account and no sign-in.

How to try it: on first launch tap Continue and allow Health access (and Motion & Fitness when asked). The Today screen then shows today's steps from Apple Health. On a device with no Health data it shows zeros; adding step samples in the Health app (Browse > Activity > Steps > Add Data) and pulling down to refresh will show them.

The walked path card appears only if Health contains a walking, running or hiking workout with a route from the last 90 days. The app does not record workouts or routes itself.

Permissions:
- HealthKit (read only): steps, walking + running distance, active energy, heart rate, workouts and workout routes. Used to show the numbers, charts and the path. Nothing is written to Health.
- HealthKit background delivery: an hourly observer on step count, used only to refresh the app's widgets.
- Motion & Fitness: the device step counter, so widgets can keep counting while the device is locked and Health data is unavailable.
- Location (when in use): only to show the user's current position on the map of their walk. It is not stored.

No data leaves the device. The app makes no network requests of its own; maps are drawn by MapKit.
```

## Asked on submit

| Question | Answer |
| --- | --- |
| Export compliance | No non-exempt encryption (already declared in Info.plist, so it may not be asked) |
| Advertising identifier (IDFA) | No |
| Content rights | No third-party content |
| Release | Manual or automatic after approval: your call |

## Not included

- An app preview video.
- Widget screenshots on a real Home Screen or Lock Screen: the simulator cannot place widgets from the command line. A capture from your iPhone can be added as a sixth iPhone image.
- Duo outer-display screenshots: the simulator was open when captured, and only one display is lit at a time. Close it in Device Hub and run `capture.sh` again to get the outer set instead.
- Localisations other than English.
- Tests: the project has no test target, so none were run.
