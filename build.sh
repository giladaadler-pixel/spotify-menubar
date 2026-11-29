#!/bin/zsh
# Builds "Spotify Menu Bar.app" and copies it into ~/Applications.
set -e
cd "$(dirname "$0")"
swift build -c release
APP="build/Spotify Menu Bar.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/SpotifyMenuBar "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
mkdir -p ~/Applications
rm -rf ~/Applications/"Spotify Menu Bar.app"
cp -R "$APP" ~/Applications/
echo "Installed to ~/Applications/Spotify Menu Bar.app"
