import GlassKit
import SwiftUI

enum StageScene: String, CaseIterable {
    case bar, tear, crumbs, parts

    /// 16:9; filmed at twice this size on a Retina display.
    static let size = CGSize(width: 1440, height: 810)

    var duration: Double {
        switch self {
        case .bar: 10.6
        case .tear: 4.6
        case .crumbs: 4.8
        case .parts: 4.8
        }
    }

    /// Second of the film the scene starts at, so the backdrop moves on from
    /// one scene to the next.
    var filmStart: Double {
        switch self {
        case .bar: 0
        case .tear: 10
        case .crumbs: 14
        case .parts: 18.2
        }
    }
}

struct StageRoot: View {
    let scene: StageScene
    let clock: StageClock
    let isStill: Bool

    var body: some View {
        TimelineView(.animation) { context in
            let t = clock.time(at: context.date)
            ZStack {
                switch scene {
                case .bar: BarScene(t: t)
                case .tear: TearScene(t: t)
                case .crumbs: CrumbScene(t: t)
                case .parts: PartsScene(t: t)
                }
            }
            .frame(width: StageScene.size.width, height: StageScene.size.height)
            .background { Lights(t: isStill ? 0 : scene.filmStart + t) }
            .overlay(alignment: .topLeading) {
                if isStill {
                    // The screen sends no frames while nothing changes. This corner
                    // always does; loop.sh crops it away.
                    Color(white: Int(t * 120).isMultiple(of: 2) ? 0.4 : 0.6).frame(width: 4, height: 4)
                }
            }
            .clipped()
        }
        .environment(\.glassAppearance, GlassAppearance(slowdown: clock.slow, reducesMotion: false))
    }
}

/// Slowly moving saturated colors, for the glass to pick up.
struct Lights: View {
    let t: Double

    var body: some View {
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
    }
}
