#!/bin/sh
# Runs the test suite with only the Command Line Tools (no Xcode).
# CLT ships Swift Testing but does not put it on the default search path.
set -e
CLT="$(xcode-select -p)"
F="$CLT/Library/Developer/Frameworks"
L="$CLT/Library/Developer/usr/lib"
cd "$(dirname "$0")/.."
exec swift test \
  -Xswiftc -F -Xswiftc "$F" \
  -Xlinker -F -Xlinker "$F" \
  -Xlinker -rpath -Xlinker "$F" \
  -Xlinker -rpath -Xlinker "$L" "$@"
