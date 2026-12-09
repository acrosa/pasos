# Pasos: App Store notes

What is particular to this app. Read before preparing a release; add to it when something is corrected.

## Facts

- Store name: Pasos. App Store Connect app ID 6844845294.
- Bundle IDs: `co.alfajor.pasos` (app), `co.alfajor.pasos.widgets` (widgets). The prefix and the team are set in the git-ignored `Config/Local.xcconfig`; the repository is public, so keep the team ID, any API Key ID and Issuer ID out of it.
- Versions: `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `project.yml`, once for each of the two targets. Keep them equal, then `xcodegen generate`.
- No site yet (the user will make one later). Privacy policy and support pages are `docs/privacy.md` and `docs/support.md`, served from the GitHub repository: https://github.com/acrosa/pasos/blob/main/docs/privacy.md and .../support.md. They load only after a push.
- No test target.
- First release: 1.0 (1), prepared 2026-12-08.

## Screenshots

- `appstore/screenshots/capture.sh`. Simulators: iPhone 18 Pro (1206 × 2622), iPad Pro 13-inch (M5) (2064 × 2752), iPhone Duo.
- Every shot launches with `-demo` (sample data, compiled into debug builds only, writes nothing). Others: `-bottom` (scrolled to the end), `-path` (open the walk), `-play` (start playback), `-goal` (goal sheet). None is destructive.
- Only one Duo display is lit at a time. Closed, `--display=LCD` (outer, 1398 × 2034); opened by hand in Device Hub, `--display=LCD-1` (inner, 2853 × 2007) and the outer capture is black. The script picks whichever is lit.
- On iPad and the open Duo the whole page fits one screen, so there is no separate "week" shot there.
- The skill's framer takes its background from the capture's edge (green on a map); the script patches in a `BG` colour: F6F5F2 light, 121011 dark. Caption font: Figtree SemiBold.
- Captions: "Your steps today,|at a glance." · "Replay your walk|on a 3D map." · "Look back over|the last seven days." · "Set a daily goal|that suits you." · "Light or dark,|it follows your phone."

## Listing

- Plain and short. Mention Apple Health (required for HealthKit apps) but no other brands.
- App Privacy: Data Not Collected. Re-check the code for network calls before repeating that.

## Artwork

- Six directions generated 2026-12-08 in `appstore/artwork/generated` (art1 to art6, `sheet.png`): 1 studio ceramic gauge, 2 clay park diorama, 3 macro wooden bars, 4 dark glowing gauge, 5 gradient with footprints, 6 flat poster. The user chose 3 (macro wooden bars on paper). `header.png`, `search.png` and `universal.png` are separate re-renders of it (`generated/art3-*.png`), reframed with the fan pulled back to fit each safe area.

## Corrections from the user

- Wants a top-quality submission, including the product page header and search artwork (2026-12-08).
