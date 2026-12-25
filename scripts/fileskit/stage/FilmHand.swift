import AppKit
import GlassKit
import SwiftUI

/// The pointer in the film. The real one is never touched.
@MainActor
@Observable
final class FilmPointer {
    private var from = CGPoint.zero
    private var to = CGPoint.zero
    private var began = Date.distantPast
    private var duration = 0.0
    var isPressed = false
    /// The toolbar item being dragged, drawn under the pointer as the system's drag image is.
    var carried: String?

    func jump(to point: CGPoint) { (from, to, duration) = (point, point, 0) }

    func glide(to point: CGPoint, over seconds: Double) {
        from = position(at: .now)
        to = point
        began = .now
        duration = seconds * FilmStage.slow
    }

    /// From the stage's top left corner. Eases in and out along a slight arc, as a hand does.
    func position(at date: Date) -> CGPoint {
        guard duration > 0 else { return to }
        let x = min(max(date.timeIntervalSince(began) / duration, 0), 1)
        let eased = x * x * x * (x * (x * 6 - 15) + 10)
        let bow = sin(eased * .pi) * hypot(to.x - from.x, to.y - from.y) * 0.05
        return CGPoint(x: from.x + (to.x - from.x) * eased, y: from.y + (to.y - from.y) * eased - bow)
    }
}

struct PointerView: View {
    let pointer: FilmPointer
    let time: FilmTime

    var body: some View {
        TimelineView(.animation) { context in
            let point = pointer.position(at: context.date)
            ZStack(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    if let carried = pointer.carried {
                        GlassBarDragPreview { FilesToolbarCatalog.icon(carried) }
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(duration: 0.25 * FilmStage.slow), value: pointer.carried)
                .offset(x: point.x - 18, y: point.y - 18)
                Image(nsImage: NSCursor.arrow.image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34 * NSCursor.arrow.image.size.height / NSCursor.arrow.image.size.width)
                    .scaleEffect(pointer.isPressed ? 0.86 : 1, anchor: .topLeading)
                    .animation(.spring(duration: 0.18 * FilmStage.slow), value: pointer.isPressed)
                    .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                    .offset(x: point.x - 8, y: point.y - 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Moves the film's pointer and presses what is under it, by handing mouse
/// events to the stage window only.
@MainActor
final class FilmHand {
    let window: NSWindow
    let stage: NSRect
    let pointer: FilmPointer
    let time: FilmTime
    let model: FilesModel
    private(set) var missing: [String] = []

    init(window: NSWindow, stage: NSRect, pointer: FilmPointer, time: FilmTime, model: FilesModel) {
        (self.window, self.stage, self.pointer, self.time, self.model) = (window, stage, pointer, time, model)
    }

    /// Waits until the scene is `seconds` old.
    func at(_ seconds: Double) async {
        let left = seconds - time.seconds()
        if left > 0 { await wait(left) }
    }

    /// Waits this long in the film's time.
    func wait(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds * FilmStage.slow))
    }

    func glide(to point: CGPoint, over seconds: Double) async {
        pointer.glide(to: point, over: seconds)
        await wait(seconds)
    }

    /// Glides to a button or a name on screen and clicks it.
    func click(_ title: String, over seconds: Double = 0.45) async {
        // A view that has just appeared takes a moment to answer.
        for _ in 0..<20 where place(of: title) == nil { await wait(0.05) }
        guard let spot = place(of: title) else { return missing.append(title) }
        await glide(to: spot.point, over: seconds)
        pointer.isPressed = true
        if spot.window.attachedSheet == nil, spot.window !== window {
            // An alert's button waits for the mouse to come up before it returns.
            if let up = event(.leftMouseUp, in: spot.window) { NSApp.postEvent(up, atStart: false) }
            send(.leftMouseDown, to: spot.window)
        } else {
            send(.leftMouseDown, to: spot.window)
            await wait(0.095)
            send(.leftMouseUp, to: spot.window)
        }
        await wait(0.06)
        pointer.isPressed = false
    }

    /// Shows a click whose effect is `action`: tables and menus take the mouse
    /// for themselves until it comes up, which would stop the film.
    func press(_ spot: CGPoint?, _ name: String, over seconds: Double = 0.45, action: () -> Void) async {
        guard let spot else { return missing.append(name) }
        await glide(to: spot, over: seconds)
        pointer.isPressed = true
        await wait(0.08)
        action()
        await wait(0.07)
        pointer.isPressed = false
    }

    /// Drags an item from the palette into the toolbar, beside `target`. The bar
    /// is told what a real drag tells it.
    func carry(_ id: String, called title: String, beside target: String, called targetTitle: String) async {
        guard let from = place(of: title)?.point, let to = place(of: targetTitle)?.point else {
            return missing.append("\(title) → \(targetTitle)")
        }
        let hover = GlassBarHover(dragged: id, target: target, placement: .after)
        await glide(to: from, over: 0.45)
        pointer.isPressed = true
        pointer.carried = id
        await wait(0.16)
        pointer.glide(to: CGPoint(x: to.x + 22, y: to.y), over: 0.75)
        await wait(0.52)
        ToolbarLayout.files.hover = hover
        await wait(0.56)
        pointer.isPressed = false
        pointer.carried = nil
        ToolbarLayout.files.drop(hover)
    }

    private func event(_ type: NSEvent.EventType, in window: NSWindow) -> NSEvent? {
        let point = pointer.position(at: .now)
        let screen = NSPoint(x: stage.minX + point.x, y: stage.maxY - point.y)
        return NSEvent.mouseEvent(
            with: type, location: window.convertPoint(fromScreen: screen), modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1)
    }

    private func send(_ type: NSEvent.EventType, to window: NSWindow) {
        if let event = event(type, in: window) { window.sendEvent(event) }
    }

    // MARK: Finding things

    /// The middle of a row's name in the list view.
    func row(_ name: String) -> CGPoint? {
        guard let index = model.visibleRows.firstIndex(where: { $0.name == name }) else { return nil }
        var views = window.contentView.map { [$0] } ?? []
        while !views.isEmpty {
            let view = views.removeFirst()
            if let table = view as? NSTableView, index < table.numberOfRows {
                let rect = window.convertToScreen(table.convert(table.rect(ofRow: index), to: nil))
                return CGPoint(x: rect.minX + 120 - stage.minX, y: stage.maxY - rect.midY)
            }
            views += view.subviews
        }
        return nil
    }

    /// The element called `title` in the sheet, the popover or the window, in that order.
    func place(of title: String) -> (point: CGPoint, window: NSWindow)? {
        let popovers = (window.childWindows ?? []).filter(\.isVisible)
        for candidate in [window.attachedSheet].compactMap({ $0 }) + popovers + [window] {
            if let point = place(of: title, in: candidate) { return (point, candidate) }
        }
        return nil
    }

    /// The middle of the element, from the stage's top left corner.
    private func place(of title: String, in window: NSWindow) -> CGPoint? {
        var queue: [NSObject] = [window]
        var fallback: CGRect?
        while !queue.isEmpty {
            let element = queue.removeFirst()
            if ["Label", "Title", "Value", "Help"].contains(where: { ask($0, element) as? String == title }),
                let frame = (ask("Frame", element) as? NSValue)?.rectValue, frame.width > 0
            {
                if ask("Role", element) as? String == NSAccessibility.Role.button.rawValue {
                    return CGPoint(x: frame.midX - stage.minX, y: stage.maxY - frame.midY)
                }
                fallback = fallback ?? frame
            }
            queue += (ask("Children", element) as? [Any] ?? []).compactMap { $0 as? NSObject }
        }
        return fallback.map { CGPoint(x: $0.midX - stage.minX, y: stage.maxY - $0.midY) }
    }

    /// SwiftUI's accessibility nodes answer these methods without conforming to the protocol in Swift.
    private func ask(_ name: String, _ element: NSObject) -> Any? {
        let key = "accessibility" + name
        return element.responds(to: NSSelectorFromString(key)) ? element.value(forKey: key) : nil
    }
}
