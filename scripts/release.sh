#!/bin/sh
# Builds build/AniPlan.app and zips it as build/AniPlan-<version>.zip for a GitHub release.
# Uploading the zip is a manual step.
set -e
cd "$(dirname "$0")/.."
./scripts/bundle.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" build/AniPlan.app/Contents/Info.plist)
ZIP="build/AniPlan-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent build/AniPlan.app "$ZIP"
codesign --verify build/AniPlan.app && echo "codesign: ad-hoc signature ok"
shasum -a 256 "$ZIP"
echo "Built $ZIP"
