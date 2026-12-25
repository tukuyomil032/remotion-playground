import GlassKit
import SwiftUI

/// The smaller controls together, each doing its one thing.
struct PartsScene: View {
    let t: Double

    private static let query = "liquid glass"

    private var tab: String { t < 1.1 ? "Browse" : t < 2.6 ? "Saved" : "Recent" }
    private var typed: String { String(Self.query.prefix(Int(max(0, t - 1.0) / 0.1))) }
    private var number: Double { t < 0.9 ? 128 : t < 2.0 ? 1_024 : t < 3.1 ? 4_096 : 8_192 }

    var body: some View {
        VStack(spacing: 58) {
            Zoomed(zoom: 2.5) {
                GlassSegmentedPicker(["Browse", "Saved", "Recent"], selection: .constant(tab), title: { $0 }, style: .glassKit)
            }
            .frame(height: 80)
            HStack(spacing: 60) {
                Zoomed(zoom: 2.5) {
                    GlassSearchField(text: .constant(typed), prompt: "Search", clearLabel: "Clear").frame(width: 210)
                }
                .frame(width: 525, height: 80)
                Text(number.formatted())
                    .font(.system(size: 104, weight: .semibold, design: .rounded))
                    .rollingNumber(number)
                    .foregroundStyle(.white)
                    .frame(width: 330, height: 100)
            }
            Zoomed(zoom: 2.5) {
                HStack(spacing: 8) {
                    Button("Install", systemImage: "arrow.down") {}.glassButtonStyle(prominent: true)
                    Button("Cancel") {}.glassButtonStyle()
                    Button("Show in Finder", systemImage: "folder") {}.glassButtonStyle()
                }
            }
            .frame(height: 80)
        }
        .offset(y: 80)
    }
}
