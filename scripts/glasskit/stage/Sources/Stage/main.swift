import AppKit
import SwiftUI

// Usage: Stage <scene> [--out file.mov] [--slow 2] [--still]
// Plays one scene once; with --out it films its own window and quits. --still
// keeps the backdrop from moving, for the README loop.

let arguments = CommandLine.arguments
func option(_ flag: String) -> String? {
    guard let i = arguments.firstIndex(of: flag), i + 1 < arguments.count else { return nil }
    return arguments[i + 1]
}
let scene: StageScene = {
    if arguments.count > 1, let scene = StageScene(rawValue: arguments[1]) { return scene }
    print("scenes: \(StageScene.allCases.map(\.rawValue).joined(separator: " "))")
    exit(2)
}()

/// A window that draws as the active one without taking the focus: glass loses
/// its shadow and its bright edge in an inactive window. AppKit asks these
/// private methods which look to draw; this tool is never shipped.
final class StageWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    @objc(_hasActiveAppearance) func stageHasActiveAppearance() -> Bool { true }
    @objc(_hasActiveAppearanceIgnoringKeyFocus) func stageHasActiveAppearanceIgnoringKeyFocus() -> Bool { true }
    @objc(_hasKeyAppearance) func stageHasKeyAppearance() -> Bool { true }
    @objc(_hasMainAppearance) func stageHasMainAppearance() -> Bool { true }
}

enum StageError: Error { case covered }

/// A window that is fully covered stops drawing.
func checkVisible(_ window: NSWindow) throws {
    guard window.occlusionState.contains(.visible) else { throw StageError.covered }
}

final class Delegate: NSObject, NSApplicationDelegate {
    var window: StageWindow!
    var recorder: Recorder?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let clock = StageClock(slow: option("--slow").flatMap(Double.init) ?? 1)
        window = StageWindow(
            contentRect: NSRect(origin: .zero, size: StageScene.size), styleMask: [.borderless],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.ignoresMouseEvents = true
        window.contentView = NSHostingView(
            rootView: StageRoot(scene: scene, clock: clock, isStill: arguments.contains("--still"))
                .preferredColorScheme(.light))
        window.center()
        window.orderFrontRegardless()
        let window = window!
        Task { @MainActor in
            do {
                try await Task.sleep(for: .seconds(0.3))
                try checkVisible(window)
                clock.rehearse(speed: 3)
                try await Task.sleep(for: .seconds(scene.duration / 3 + 0.3))
                clock.hold()
                if let out = option("--out") {
                    let recorder = Recorder(url: URL(fileURLWithPath: out))
                    self.recorder = recorder
                    try await recorder.start(windowID: CGWindowID(window.windowNumber))
                }
                try await Task.sleep(for: .seconds(0.4))
                clock.start()
                recorder?.mark(clock.startHostTime)
                try checkVisible(window)
                try await Task.sleep(for: .seconds(scene.duration * clock.slow + 0.1))
                try checkVisible(window)
                if let recorder { print(try await recorder.finish(seconds: scene.duration * clock.slow)) }
                exit(0)
            } catch {
                print("failed: \(error)")
                exit(1)
            }
        }
    }
}

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
// Never becomes the active app, so filming leaves the keyboard alone.
app.setActivationPolicy(.prohibited)
app.run()
