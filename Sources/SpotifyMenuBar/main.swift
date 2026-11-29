import SwiftUI
import AppKit
import ServiceManagement

// MARK: - Talking to Spotify (AppleScript)

final class Spotify: ObservableObject {
    @Published var running = false
    @Published var playing = false
    @Published var track = ""
    @Published var artist = ""
    @Published var artURL: URL?
    @Published var position = 0   // seconds
    @Published var duration = 0   // seconds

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
            running = false; playing = false; track = ""; artist = ""; artURL = nil
            return
        }
        let out = run("""
        tell application "Spotify"
            set s to player state as string
            try
                set n to name of current track
                set a to artist of current track
                set u to artwork url of current track
                set d to (duration of current track) div 1000
                set p to player position as integer
            on error
                set n to ""
                set a to ""
                set u to ""
                set d to 0
                set p to 0
            end try
            return s & linefeed & n & linefeed & a & linefeed & u & linefeed & (d as string) & linefeed & (p as string)
        end tell
        """) ?? ""
        let parts = out.components(separatedBy: "\n")
        func part(_ i: Int) -> String { i < parts.count ? parts[i] : "" }
        running = true
        playing = part(0) == "playing"
        track = part(1)
        artist = part(2)
        let url = URL(string: part(3))
        if url != artURL { artURL = url }
        duration = Int(part(4)) ?? 0
        position = Int(part(5)) ?? 0
    }

    func command(_ cmd: String) {
        run("tell application \"Spotify\" to \(cmd)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.refresh() }
    }

    func seek(to seconds: Int) {
        position = seconds
        command("set player position to \(seconds)")
    }

    func open() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }
}

// MARK: - The Spotify logo, drawn for the menu bar

func spotifyLogo(size: CGFloat = 18) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
        let s = rect.width / 18
        NSBezierPath(ovalIn: rect).fill()

        // Cut the three curved bars out of the circle.
        NSGraphicsContext.current?.compositingOperation = .destinationOut
        func bar(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat,
                 _ cx: CGFloat, _ cy: CGFloat, _ width: CGFloat) {
            let p0 = NSPoint(x: x0 * s, y: y0 * s), p1 = NSPoint(x: x1 * s, y: y1 * s)
            let c = NSPoint(x: cx * s, y: cy * s)
            let path = NSBezierPath()
            path.move(to: p0)
            path.curve(to: p1,
                       controlPoint1: NSPoint(x: p0.x + 2 / 3 * (c.x - p0.x), y: p0.y + 2 / 3 * (c.y - p0.y)),
                       controlPoint2: NSPoint(x: p1.x + 2 / 3 * (c.x - p1.x), y: p1.y + 2 / 3 * (c.y - p1.y)))
            path.lineWidth = width * s
            path.lineCapStyle = .round
            path.stroke()
        }
        bar(4.0, 11.4, 14.2, 10.6, 9.0, 13.6, 2.0)
        bar(4.7, 8.5, 13.3, 7.8, 8.8, 10.3, 1.65)
        bar(5.3, 5.8, 12.4, 5.2, 8.6, 7.1, 1.3)
        return true
    }
    image.isTemplate = true   // black/white like the other menu bar icons
    return image
}

// MARK: - The pop-up box

struct PlayerView: View {
    @ObservedObject var spotify: Spotify
    private let side: CGFloat = 252
    @State private var dragPosition: Int?   // seconds, while the bar is being dragged

    var body: some View {
        VStack(spacing: 14) {
            if spotify.running && !spotify.track.isEmpty {
                AsyncImage(url: spotify.artURL) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 12).fill(.quaternary)
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)

                VStack(spacing: 12) {
                    VStack(spacing: 2) {
                        Text(spotify.track).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        Text(spotify.artist).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                    }
                    progress
                    HStack(spacing: 30) {
                        control("backward.fill", 20) { spotify.command("previous track") }
                        control(spotify.playing ? "pause.fill" : "play.fill", 28) { spotify.command("playpause") }
                        control("forward.fill", 20) { spotify.command("next track") }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .frame(width: side)
                .background(RoundedRectangle(cornerRadius: 18).fill(.thinMaterial))
            } else {
                Text(spotify.running ? "Nothing playing" : "Spotify isn't open")
                    .foregroundStyle(.secondary)
                    .frame(width: side, height: 60)
            }

            Button(action: spotify.open) {
                HStack(spacing: 6) {
                    Image(nsImage: spotifyLogo(size: 14))
                    Text("Open Spotify").font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 16).padding(.vertical, 7)
                .background(Capsule().fill(Color(red: 0.12, green: 0.84, blue: 0.38)))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
    }

    private var progress: some View {
        let shown = dragPosition ?? spotify.position
        let frac = spotify.duration > 0 ? min(1, Double(shown) / Double(spotify.duration)) : 0
        return VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.18))
                    Capsule().fill(.primary.opacity(0.65)).frame(width: geo.size.width * frac)
                }
                .frame(height: dragPosition == nil ? 5 : 8)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    // Click or drag anywhere on the bar to jump to that point in the song.
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            dragPosition = seconds(at: value.location.x, width: geo.size.width)
                        }
                        .onEnded { value in
                            spotify.seek(to: seconds(at: value.location.x, width: geo.size.width))
                            dragPosition = nil
                        }
                )
            }
            .frame(height: 14)
            .animation(.easeOut(duration: 0.12), value: dragPosition == nil)
            HStack {
                Text(time(shown))
                Spacer()
                Text("-" + time(max(0, spotify.duration - shown)))
            }
            .font(.system(size: 10).monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }

    private func seconds(at x: CGFloat, width: CGFloat) -> Int {
        guard width > 0 else { return 0 }
        return Int((min(max(x / width, 0), 1) * Double(spotify.duration)).rounded())
    }

    private func time(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    private func control(_ symbol: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        ControlButton(symbol: symbol, size: size, action: action)
    }
}

// Back / play-pause / skip button that turns a little grey under the mouse.
struct ControlButton: View {
    let symbol: String
    let size: CGFloat
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .foregroundStyle(hovering ? Color.secondary : Color.primary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.gray.opacity(hovering ? 0.22 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

// MARK: - Menu bar icon + hover behaviour

final class AppDelegate: NSObject, NSApplicationDelegate {
    let spotify = Spotify()
    var statusItem: NSStatusItem!
    let popover = NSPopover()
    var watchTimer: Timer?
    var refreshTimer: Timer?
    var outsideSince: Date?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Start automatically when the Mac starts up (shows under System Settings → Login Items).
        if SMAppService.mainApp.status != .enabled {
            do { try SMAppService.mainApp.register() }
            catch { NSLog("SpotifyMenuBar: couldn't add login item: \(error)") }
        }
        NSLog("SpotifyMenuBar: login item status = \(SMAppService.mainApp.status.rawValue)")

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let button = statusItem.button!
        button.image = spotifyLogo()
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.addTrackingArea(NSTrackingArea(rect: .zero,
                                              options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                              owner: self, userInfo: nil))

        let host = NSHostingController(rootView: PlayerView(spotify: spotify))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        popover.behavior = .applicationDefined
        popover.animates = true
    }

    @objc func mouseEntered(_ event: NSEvent) { show() }
    @objc func mouseExited(_ event: NSEvent) {}

    @objc func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            // Right-click: small menu with Quit.
            hide()
            let menu = NSMenu()
            menu.addItem(withTitle: "Quit Spotify Menu Bar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            popover.isShown ? hide() : show()
        }
    }

    func show() {
        guard !popover.isShown, let button = statusItem.button else { return }
        spotify.refresh()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        outsideSince = nil
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.spotify.refresh()
        }
        // Close the box once the mouse has left both the icon and the box for a moment.
        watchTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.checkMouse()
        }
    }

    func hide() {
        watchTimer?.invalidate(); watchTimer = nil
        refreshTimer?.invalidate(); refreshTimer = nil
        if popover.isShown { popover.performClose(nil) }
    }

    private func checkMouse() {
        guard let iconFrame = statusItem.button?.window?.frame,
              let boxFrame = popover.contentViewController?.view.window?.frame else { return }
        let zone = iconFrame.union(boxFrame).insetBy(dx: -8, dy: -8)
        if zone.contains(NSEvent.mouseLocation) {
            outsideSince = nil
        } else if let since = outsideSince {
            if Date().timeIntervalSince(since) > 0.35 { hide() }
        } else {
            outsideSince = Date()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
