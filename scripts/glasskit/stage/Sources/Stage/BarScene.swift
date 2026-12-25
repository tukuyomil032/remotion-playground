import GlassKit
import SwiftUI

/// GlassLiquidBar: buttons held and pulled, then the bar flowing into another
/// screen's buttons, and a group tearing apart and melting back.
struct BarScene: View {
    let t: Double

    /// One press played by the clock: down at `start`, pulled, let go at `end`.
    private struct Pull {
        let id: String
        let start, end: Double
        let drag: CGSize
    }

    private static let pulls = [
        Pull(id: "search", start: 0.75, end: 2.05, drag: CGSize(width: -62, height: 0)),
        Pull(id: "list", start: 2.35, end: 3.35, drag: CGSize(width: 8, height: 44)),
        Pull(id: "forward", start: 3.6, end: 4.65, drag: CGSize(width: 58, height: 0)),
    ]

    private var press: GlassScriptedPress? {
        guard let pull = Self.pulls.first(where: { t >= $0.start && t < $0.end }) else { return nil }
        let share = ease(t, pull.start + 0.18, pull.start + 0.7)
        return GlassScriptedPress(
            id: pull.id, drag: CGSize(width: pull.drag.width * share, height: pull.drag.height * share))
    }

    private var groups: [[GlassBarSlot]] {
        if t >= 5.3, t < 7.1 {
            return [[icon("back", "chevron.left")], [field]]
        }
        let views = [icon("grid", "square.grid.2x2"), icon("list", "list.bullet"), icon("columns", "rectangle.split.3x1")]
        let sides = [icon("back", "chevron.left"), icon("forward", "chevron.right")]
        // The views tear into three, then melt back into one.
        let middle = t >= 8.1 && t < 9.1 ? views.map { [$0] } : [views]
        return [sides] + middle + [[icon("search", "magnifyingglass")]]
    }

    var body: some View {
        Zoomed(zoom: 3.4) {
            GlassLiquidBar(
                groups: groups, universe: ["back", "forward", "field", "grid", "list", "columns", "search"]
            )
            .environment(\.glassScriptedPress, press)
            // Apple's melting, as MC-Vector's Files toolbar uses it.
            .environment(\.glassMeltStyle, .system)
        }
        .offset(y: 70)
    }

    private var field: GlassBarSlot {
        GlassBarSlot(id: "field", width: 236, help: "Search") {
            HStack(spacing: 0) {
                Sharp { zoom in
                    HStack(spacing: 7 * zoom) {
                        Image(systemName: "magnifyingglass")
                        Text("Search").opacity(0.6)
                    }
                    .font(.system(size: 14 * zoom, weight: .medium))
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 13)
        }
    }

    private func icon(_ id: String, _ symbol: String) -> GlassBarSlot {
        GlassBarSlot(id: id, width: 40, help: id) {
            Sharp { Image(systemName: symbol).font(.system(size: 15 * $0, weight: .medium)) }
        }
    }
}
