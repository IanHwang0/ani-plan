#!/bin/sh
# Builds a release binary and wraps it in build/AniPlan.app (no Xcode needed).
set -e
cd "$(dirname "$0")/.."
swift build -c release
APP=build/AniPlan.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [ -d Assets/Sprites ]; then cp -R Assets/Sprites "$APP/Contents/Resources/Sprites"; fi
if [ -d Assets/SpritesSoft ]; then cp -R Assets/SpritesSoft "$APP/Contents/Resources/SpritesSoft"; fi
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
  <key>CFBundleShortVersionString</key><string>0.3.1</string>
  <key>CFBundleVersion</key><string>3</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "warning: ad-hoc codesign failed"
echo "Built $APP"
