#!/bin/sh
# Builds a release binary and wraps it in build/StreakWidget.app (no Xcode needed).
set -e
cd "$(dirname "$0")/.."
swift build -c release
APP=build/StreakWidget.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/StreakWidget "$APP/Contents/MacOS/StreakWidget"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>StreakWidget</string>
  <key>CFBundleDisplayName</key><string>StreakWidget</string>
  <key>CFBundleIdentifier</key><string>io.github.streakwidget</string>
  <key>CFBundleExecutable</key><string>StreakWidget</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "warning: ad-hoc codesign failed"
echo "Built $APP"
