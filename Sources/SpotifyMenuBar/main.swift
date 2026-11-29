import SwiftUI
import AppKit

// Talks to the Spotify app with AppleScript.
final class Spotify: ObservableObject {
    @Published var running = false
    @Published var playing = false
    @Published var track = ""
    @Published var artist = ""

    private var timer: Timer?

    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    @discardableResult
    private func run(_ source: String) -> String? {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        return error == nil ? result?.stringValue : nil
    }

    func refresh() {
        // Only ask Spotify for info if it's already open, so we never launch it by accident.
        let isOpen = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
        guard isOpen else {
            running = false; playing = false; track = ""; artist = ""
            return
        }
        let out = run("""
        tell application "Spotify"
            set s to player state as string
            try
                set n to name of current track
                set a to artist of current track
            on error
                set n to ""
                set a to ""
            end try
            return s & "\n" & n & "\n" & a
        end tell
        """) ?? ""
        let parts = out.components(separatedBy: "\n")
        running = true
        playing = parts.first == "playing"
        track = parts.count > 1 ? parts[1] : ""
        artist = parts.count > 2 ? parts[2] : ""
    }

    func command(_ cmd: String) {
        run("tell application \"Spotify\" to \(cmd)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.refresh() }
    }

    func open() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }
}

struct PanelView: View {
    @ObservedObject var spotify: Spotify

    var body: some View {
        VStack(spacing: 12) {
            if spotify.running && !spotify.track.isEmpty {
                VStack(spacing: 2) {
                    Text(spotify.track).font(.headline).lineLimit(1)
                    Text(spotify.artist).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
                HStack(spacing: 24) {
                    button("backward.fill") { spotify.command("previous track") }
                    button(spotify.playing ? "pause.fill" : "play.fill", size: 26) { spotify.command("playpause") }
                    button("forward.fill") { spotify.command("next track") }
                }
            } else {
                Text(spotify.running ? "Nothing playing" : "Spotify isn't open")
                    .foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Button("Open Spotify") { spotify.open() }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .buttonStyle(.borderless)
        }
        .padding(14)
        .frame(width: 260)
        .onAppear { spotify.refresh() }
    }

    private func button(_ symbol: String, size: CGFloat = 18, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size))
        }
        .buttonStyle(.borderless)
    }
}

struct SpotifyMenuBarApp: App {
    @StateObject private var spotify = Spotify()

    var body: some Scene {
        MenuBarExtra {
            PanelView(spotify: spotify)
        } label: {
            Image(systemName: "music.note")
        }
        .menuBarExtraStyle(.window)
    }
}

SpotifyMenuBarApp.main()
