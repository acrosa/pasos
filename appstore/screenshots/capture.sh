#!/bin/zsh
# Captures App Store screenshots in the simulator and composes the framed, captioned set.
# Run from the repository root:  appstore/screenshots/capture.sh
#
# Simulator only. Every shot uses -demo (sample data, debug builds only); nothing is written.
set -euo pipefail

PROJECT_FLAG=(-project Pasos.xcodeproj)
SCHEME=Pasos
APP_NAME=Pasos.app
PHONE_NAME="${PHONE_NAME:-iPhone 18 Pro}"            # 1206 x 2622
PAD_NAME="${PAD_NAME:-iPad Pro 13-inch (M5)}"        # 2064 x 2752
DUO_NAME="${DUO_NAME:-iPhone Duo}"                   # outer 1398 x 2034, inner 2853 x 2007
FONT=Pasos/Fonts/Figtree-SemiBold.ttf
SKILL=~/.claude/skills/appstore-release/scripts

OUT=appstore/screenshots; RAW=$OUT/raw; TMP=$(mktemp -d)
# Prefer a simulator that is already booted (the Duo has to be opened by hand in Device Hub).
udid() { xcrun simctl list devices available | grep -F "$1 (" | sort -t'(' -k3 | grep -oE '[0-9A-F-]{36}' | head -1; }
PHONE=$(udid "$PHONE_NAME"); PAD=$(udid "$PAD_NAME"); DUO=$(udid "$DUO_NAME")
DEVICES=($PHONE $PAD $DUO)

xcodegen generate >/dev/null
xcodebuild $PROJECT_FLAG -scheme $SCHEME -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build build | grep -E "error:|BUILD" || true
APP=build/Build/Products/Debug-iphonesimulator/$APP_NAME
[[ -d "$APP" ]] || { echo "Build failed"; exit 1; }
BUNDLE=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" $APP/Info.plist)

for d in $DEVICES; do
  xcrun simctl boot $d 2>/dev/null || true
  xcrun simctl bootstatus $d >/dev/null
  xcrun simctl install $d "$APP"
  xcrun simctl ui $d appearance light
  xcrun simctl status_bar $d override --time "9:41" --batteryState charged --batteryLevel 100 \
    --cellularBars 4 --wifiBars 3 --dataNetwork wifi 2>/dev/null || true
done

mkdir -p $RAW
shot() {    # device name seconds display launch-arguments…
  local d=$1 n=$2 w=$3 disp=$4; shift 4
  xcrun simctl terminate $d $BUNDLE >/dev/null 2>&1 || true
  xcrun simctl launch $d $BUNDLE -demo "$@" >/dev/null
  sleep $w
  xcrun simctl io $d screenshot ${disp:+--display=$disp} $TMP/$n.png >/dev/null 2>&1
  cp $TMP/$n.png $RAW/$n.png
}
shot $PHONE p-today 8 ""
shot $PHONE p-week 9 "" -bottom
shot $PHONE p-walk 13 "" -path -play
shot $PHONE p-goal 8 "" -goal
xcrun simctl ui $PHONE appearance dark
shot $PHONE p-dark 8 ""
xcrun simctl ui $PHONE appearance light

shot $PAD i-today 9 ""
shot $PAD i-walk 14 "" -path -play
shot $PAD i-goal 8 "" -goal

# Duo: only one display is lit at a time. Closed (a fresh boot) it is the outer one; opened by
# hand in Device Hub it is the inner one, and the outer capture comes back black.
duo() { shot $DUO $1-today 10 $2; shot $DUO $1-walk 14 $2 $3 -play; shot $DUO $1-goal 8 $2 -goal; }
lit() { [[ $(stat -f%z $1) -gt 300000 ]]; }
xcrun simctl io $DUO screenshot --display=LCD-1 $TMP/probe.png >/dev/null 2>&1 || true
INNER=0; [[ -f $TMP/probe.png ]] && lit $TMP/probe.png && INNER=1
if [[ $INNER == 1 ]]; then duo f LCD-1 ""; else duo d LCD -path; fi
for d in $DEVICES; do xcrun simctl terminate $d $BUNDLE >/dev/null 2>&1 || true; done

# The skill's framer takes its background from the capture's edge, which on a map is green.
# BG pins it to the app's ground colour instead.
sed 's|c.setFillColor(edgeColour(images\[0\]))|c.setFillColor(ProcessInfo.processInfo.environment["BG"].flatMap { UInt32($0, radix: 16) }.map { CGColor(srgbRed: CGFloat(($0 >> 16) \& 255) / 255, green: CGFloat(($0 >> 8) \& 255) / 255, blue: CGFloat($0 \& 255) / 255, alpha: 1) } ?? edgeColour(images[0]))|' \
  $SKILL/frame-screenshot.swift > $TMP/frame.swift
grep -q '"BG"' $TMP/frame.swift || { echo "frame patch did not apply"; exit 1; }
swiftc -O $TMP/frame.swift -o $TMP/frame
swiftc -O $SKILL/resize.swift -o $TMP/resize
export BG=F6F5F2
frame() {  # folder prefix width height
  mkdir -p $OUT/$1
  $TMP/frame $OUT/$1/01-today.png $3 $4 "Your steps today,|at a glance." dark $FONT $RAW/$2-today.png
  $TMP/frame $OUT/$1/02-walk.png $3 $4 "Replay your walk|on a 3D map." dark $FONT $RAW/$2-walk.png
  local n=3
  # Only the phone needs a second screen for the week; on wider displays it is on the first.
  if [[ -f $RAW/$2-week.png ]]; then
    $TMP/frame $OUT/$1/03-week.png $3 $4 "Look back over|the last seven days." dark $FONT $RAW/$2-week.png; n=4
  fi
  $TMP/frame $OUT/$1/0$n-goal.png $3 $4 "Set a daily goal|that suits you." dark $FONT $RAW/$2-goal.png
}
frame iphone p 1206 2622
BG=121011 $TMP/frame $OUT/iphone/05-dark.png 1206 2622 "Light or dark,|it follows your phone." light $FONT $RAW/p-dark.png
rm -rf $OUT/ipad-13; frame ipad-13 i 2064 2752
rm -rf $OUT/duo; mkdir -p $OUT/duo
if [[ $INNER == 1 ]]; then
  # Inner display, on its side: uploaded as captured (opaque), no frame or caption.
  n=1; for k in today walk goal; do $TMP/resize $RAW/f-$k.png $OUT/duo/0$n-open-$k.png 2853 2007; n=$((n+1)); done
else
  frame duo d 1398 2034
fi

sips -g pixelWidth -g pixelHeight -g hasAlpha $OUT/*/0*.png | grep -v '^ *$' | paste - - - - | sed 's|.*/screenshots/||'
