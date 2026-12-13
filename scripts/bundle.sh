#!/bin/sh
# Builds a release binary and wraps it in build/AniPlan.app (no Xcode needed).
# For a test copy that runs beside the installed app, give it its own id:
#   BUNDLE_ID=io.github.streakwidget.dev ./scripts/bundle.sh
# The same id would quit the installed app on launch (main.swift) and share its settings.
set -e
cd "$(dirname "$0")/.."
swift build -c release
APP=build/AniPlan.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [ -d Assets/Sprites ]; then cp -R Assets/Sprites "$APP/Contents/Resources/Sprites"; fi
if [ -d Assets/SpritesSoft ]; then cp -R Assets/SpritesSoft "$APP/Contents/Resources/SpritesSoft"; fi
if [ -d Assets/Props ]; then cp -R Assets/Props "$APP/Contents/Resources/Props"; fi
cp .build/release/StreakWidget "$APP/Contents/MacOS/AniPlan"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>AniPlan</string>
  <key>CFBundleDisplayName</key><string>ani-plan</string>
  <key>CFBundleIdentifier</key><string>io.github.streakwidget</string>
  <key>CFBundleExecutable</key><string>AniPlan</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.4.0</string>
  <key>CFBundleVersion</key><string>6</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>ani-plan listens only after you press the mic button, until you press it again, to type what you say into a new item. The audio is not kept.</string>
  <key>NSSpeechRecognitionUsageDescription</key><string>What you say is turned into text on this Mac, for the item you are adding. Nothing is kept or sent.</string>
  <key>NSLocationUsageDescription</key><string>Your rough location picks the weather on the planner. Only a rounded spot (about 1 km) is sent to MET Norway's forecast.</string>
  <key>NSLocationWhenInUseUsageDescription</key><string>Your rough location picks the weather on the planner. Only a rounded spot (about 1 km) is sent to MET Norway's forecast.</string>
</dict>
</plist>
PLIST
if [ -n "$BUNDLE_ID" ]; then plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$APP/Contents/Info.plist"; fi
codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "warning: ad-hoc codesign failed"
echo "Built $APP"
