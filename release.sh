#!/bin/zsh
# Builds a zipped app that runs on both Intel and Apple silicon Macs.
# Usage: ./release.sh   -> creates build/SpotifyMenuBar.zip
set -e
cd "$(dirname "$0")"
swift build -c release --triple arm64-apple-macosx13.0
swift build -c release --triple x86_64-apple-macosx13.0
APP="build/Spotify Menu Bar.app"
rm -rf "$APP" build/SpotifyMenuBar.zip
mkdir -p "$APP/Contents/MacOS"
lipo -create \
  .build/arm64-apple-macosx/release/SpotifyMenuBar \
  .build/x86_64-apple-macosx/release/SpotifyMenuBar \
  -output "$APP/Contents/MacOS/SpotifyMenuBar"
cp Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
ditto -c -k --keepParent "$APP" build/SpotifyMenuBar.zip
echo "Created build/SpotifyMenuBar.zip ($(lipo -archs "$APP/Contents/MacOS/SpotifyMenuBar"))"
