import AppKit
import AVFoundation
import GlassKit
import MCVectorCore
import SwiftUI

// Films the real Files view for the FilesKit promo. build.sh copies these files
// into a scratch checkout of MC-Vector, where the view still lives, and starts
// FilmStage instead of the app.
//
// Usage: MCVector <scene> [--out file.mov] [--at normal|behind]

@MainActor
enum FilmStage {
    /// 16:9; filmed at twice this size on a Retina display.
    static let size = CGSize(width: 1440, height: 810)
    /// The app window on the stage, from the top left corner.
    static let windowFrame = CGRect(x: 112, y: 176, width: 1216, height: 594)
    static let serverID = "server-1"
    /// Everything plays this much slower than in the film, and film.sh speeds it
    /// up again: twice the frames for every movement. build.sh slows GlassKit's
    /// animations and the views' own timers by the same amount.
    static let slow = 2.0

    static func run() -> Never {
        let arguments = CommandLine.arguments
        guard arguments.count > 1, let scene = FilmScene.all[arguments[1]] else {
            print("scenes: \(FilmScene.all.keys.sorted().joined(separator: " "))")
            exit(2)
        }
        func option(_ flag: String) -> String? {
            arguments.firstIndex(of: flag).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        }
        // Only ever the demo folder: never the data of the app someone uses.
        guard let data = ProcessInfo.processInfo.environment["MCVECTOR_DATA_DIR"],
            Bundle.main.bundleIdentifier == "com.tukuyomi032.fileskit.film",
            case .ready(let directory)? = try? CoreClient.start(),
            URL(fileURLWithPath: directory).resolvingSymlinksInPath()
                == URL(fileURLWithPath: data).resolvingSymlinksInPath()
        else {
            print("failed: not running on the demo folder")
            exit(1)
        }
        L10n.configure(locale: "en")
        let app = NSApplication.shared
        let delegate = FilmDelegate(scene: scene, out: option("--out"), isBehind: option("--at") != "normal")
        app.delegate = delegate
        // Never becomes the active app, so filming leaves the keyboard alone.
        app.setActivationPolicy(.prohibited)
        app.run()
        exit(0)
    }
}

/// A window that draws as the active one without taking the focus, and keeps
/// drawing while other windows cover it. AppKit asks the private methods which
/// look to draw; this tool is never shipped.
final class FilmWindow: NSWindow {
    var actsActive = true
    override var occlusionState: NSWindow.OcclusionState { .visible }
    override var isKeyWindow: Bool { actsActive }
    override var isMainWindow: Bool { actsActive }
    @objc(_hasActiveAppearance) func filmHasActiveAppearance() -> Bool { true }
    @objc(_hasActiveAppearanceIgnoringKeyFocus) func filmHasActiveAppearanceIgnoringKeyFocus() -> Bool { true }
    @objc(_hasKeyAppearance) func filmHasKeyAppearance() -> Bool { true }
    @objc(_hasMainAppearance) func filmHasMainAppearance() -> Bool { true }
}

@MainActor
final class FilmDelegate: NSObject, NSApplicationDelegate {
    let scene: FilmScene
    let out: String?
    let isBehind: Bool
    let app = AppState()
    let feedback = FeedbackCenter()
    lazy var runtime = ServerRuntime(feedback: feedback)
    var windows: [NSWindow] = []

    init(scene: FilmScene, out: String?, isBehind: Bool) {
        self.scene = scene
        self.out = out
        self.isBehind = isBehind
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { @MainActor in
            do {
                print(try await film())
                exit(0)
            } catch {
                print("failed: \(error)")
                exit(1)
            }
        }
    }

    private func film() async throws -> String {
        await app.reloadServers()
        app.navigate(to: .files)
        let model = app.files(for: FilmStage.serverID)
        model.showsHidden = false
        await model.reload()

        guard let screen = NSScreen.main else { throw CocoaError(.featureUnsupported) }
        let size = FilmStage.size
        let stage = NSRect(
            x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2, width: size.width,
            height: size.height)
        // Below every ordinary window unless asked otherwise, so filming does not get in the way.
        let base = isBehind ? NSWindow.Level.normal.rawValue - 20 : NSWindow.Level.floating.rawValue

        let time = FilmTime()
        let backdrop = window(stage, [.borderless], level: base)
        backdrop.contentView = NSHostingView(rootView: Lights(time: time, start: scene.filmStart))

        let frame = FilmStage.windowFrame
        let window = window(
            NSRect(x: stage.minX + frame.minX, y: stage.maxY - frame.maxY, width: frame.width, height: frame.height),
            [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], level: base + 1)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.toolbarStyle = .unified
        let hosting = NSHostingController(
            rootView: FilesView(serverID: FilmStage.serverID)
                .environment(app).environment(feedback).environment(runtime)
                .feedbackHost(feedback)
                .environment(\.locale, Locale(identifier: "en"))
                .environment(\.controlActiveState, .key)
                .environment(\.glassAppearance, GlassAppearance(slowdown: FilmStage.slow, reducesMotion: false))
                .appGlass(haptics: false))
        hosting.sceneBridgingOptions = [.all]
        hosting.sizingOptions = []
        window.contentViewController = hosting
        window.setFrame(
            NSRect(x: stage.minX + frame.minX, y: stage.maxY - frame.maxY, width: frame.width, height: frame.height),
            display: true)

        let pointer = FilmPointer()
        let overlay = self.window(stage, [.borderless], level: base + 6)
        overlay.isOpaque = false
        overlay.backgroundColor = .clear
        overlay.ignoresMouseEvents = true
        overlay.contentView = NSHostingView(rootView: PointerView(pointer: pointer, time: time))

        backdrop.hasShadow = false
        backdrop.orderFrontRegardless()
        backdrop.addChildWindow(window, ordered: .above)
        backdrop.addChildWindow(overlay, ordered: .above)
        window.level = NSWindow.Level(rawValue: base + 1)
        overlay.level = NSWindow.Level(rawValue: base + 6)
        // SwiftUI builds its accessibility tree, used to find the buttons, only once asked.
        NSApp.perform(
            NSSelectorFromString("accessibilitySetValue:forAttribute:"), with: true as NSNumber,
            with: "AXEnhancedUserInterface")
        try await Task.sleep(for: .seconds(1.6))
        await scene.prepare(model)
        try await Task.sleep(for: .seconds(0.6))
        if scene.rehearsesToolbar {
            // The first opening is slow to draw; the film shows the second.
            model.isCustomizingToolbar = true
            try await Task.sleep(for: .seconds(1.5))
            model.isCustomizingToolbar = false
        }
        try await Task.sleep(for: .seconds(1.2))

        let hand = FilmHand(window: window, stage: stage, pointer: pointer, time: time, model: model)
        pointer.jump(to: scene.pointerStart)
        var recorder: FilmRecorder?
        if let out {
            let new = FilmRecorder(url: URL(fileURLWithPath: out))
            try await new.start(windowID: CGWindowID(backdrop.windowNumber))
            recorder = new
        }
        try await Task.sleep(for: .seconds(0.5))
        time.start()
        recorder?.mark(time.startHostTime)
        let play = Task { @MainActor in await scene.play(hand) }
        try await Task.sleep(for: .seconds(scene.duration * FilmStage.slow + 0.1))
        play.cancel()
        let missing = hand.missing.isEmpty ? "" : " MISSING: \(hand.missing)"
        print("backdrop drawn \(time.draws) times")
        guard let recorder else { return "played\(missing)" }
        return try await recorder.finish(seconds: scene.duration * FilmStage.slow) + missing
    }

    private func window(_ frame: NSRect, _ style: NSWindow.StyleMask, level: Int) -> FilmWindow {
        let window = FilmWindow(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = NSWindow.Level(rawValue: level)
        window.appearance = NSAppearance(named: .aqua)
        window.setFrame(frame, display: false)
        window.collectionBehavior = [.stationary, .ignoresCycle]
        windows.append(window)
        return window
    }
}

/// Seconds since the scene began.
@Observable
@MainActor
final class FilmTime {
    private(set) var startDate: Date?
    private(set) var startHostTime = CMTime.zero

    func start() {
        startHostTime = CMClockGetTime(CMClockGetHostTimeClock())
        startDate = Date()
    }

    /// How often the backdrop was drawn: tells a slow stage from a slow recorder.
    @ObservationIgnored private(set) var draws = 0
    func tick(at date: Date) -> Double {
        if startDate != nil { draws += 1 }
        return seconds(at: date)
    }

    func seconds(at date: Date = .now) -> Double { startDate.map { max(0, date.timeIntervalSince($0) / FilmStage.slow) } ?? 0 }
}

/// Slowly moving saturated colors, the same as in the GlassKit film.
struct Lights: View {
    let time: FilmTime
    let start: Double

    var body: some View {
        TimelineView(.animation) { context in
            let t = start + time.tick(at: context.date)
            let a = Float(0.07 * sin(t * 0.7))
            let b = Float(0.07 * cos(t * 0.55))
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5 + a, 0], [1, 0],
                    [0, 0.5 + b], [0.5 - b, 0.5 + a], [1, 0.5 - a],
                    [0, 1], [0.5 - a, 1], [1, 1],
                ],
                colors: [
                    Color(red: 0.05, green: 0.16, blue: 0.62), Color(red: 0.2, green: 0.2, blue: 0.95),
                    Color(red: 0.42, green: 0.14, blue: 0.86),
                    Color(red: 0.02, green: 0.42, blue: 0.86), Color(red: 0.36, green: 0.16, blue: 0.88),
                    Color(red: 0.86, green: 0.16, blue: 0.62),
                    Color(red: 0.0, green: 0.56, blue: 0.72), Color(red: 0.62, green: 0.14, blue: 0.76),
                    Color(red: 0.98, green: 0.4, blue: 0.32),
                ])
                // Soft enough to draw small and enlarge, which leaves the time to the window.
                .frame(width: FilmStage.size.width / 6, height: FilmStage.size.height / 6)
                .drawingGroup()
                .scaleEffect(6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
