# Spotify Menu Bar

A tiny macOS menu bar app for Spotify. Hover over the Spotify icon in the menu bar to get a pop-up with:

- the album cover, song name and artist
- a progress bar you can click or drag to jump anywhere in the song
- back, play/pause and skip buttons
- an **Open Spotify** button

Right-click the icon to quit. The app starts automatically when you log in.

## Download (easiest)

You need macOS 13 or later and the Spotify desktop app.

1. Download **SpotifyMenuBar.zip** from the [latest release](https://github.com/giladaadler-pixel/spotify-menubar/releases/latest).
2. Double-click the zip, then drag **Spotify Menu Bar** into your **Applications** folder.
3. Open it. macOS will say it can't check the app for malware, because the app isn't signed with a paid Apple developer account. Click **Done**, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
4. The first time you use the controls, click **Allow** so it can control Spotify.

## Build it yourself

Requires macOS 13 or later, the Spotify desktop app, and Swift (Xcode or the Command Line Tools).

```bash
./build.sh
```

This builds `Spotify Menu Bar.app` and copies it into `~/Applications`. Open it from there.
The first time you use the controls, macOS asks for permission to control Spotify: click **Allow**.

Tip: hold **⌘ Command** and drag the icon to move it anywhere in the menu bar.

Not affiliated with Spotify.
