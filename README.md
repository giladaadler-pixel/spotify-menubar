# Spotify Menu Bar

A tiny macOS menu bar app for Spotify. Hover over the Spotify icon in the menu bar to get a pop-up with:

- the album cover, song name and artist
- a progress bar you can click or drag to jump anywhere in the song
- back, play/pause and skip buttons
- an **Open Spotify** button

Right-click the icon to quit. The app starts automatically when you log in.

## Requirements

- macOS 13 or later
- The Spotify desktop app
- Swift (Xcode or the Command Line Tools)

## Build and install

```bash
./build.sh
```

This builds `Spotify Menu Bar.app` and copies it into `~/Applications`. Open it from there.
The first time you use the controls, macOS asks for permission to control Spotify: click **Allow**.

Tip: hold **⌘ Command** and drag the icon to move it anywhere in the menu bar.

Not affiliated with Spotify.
