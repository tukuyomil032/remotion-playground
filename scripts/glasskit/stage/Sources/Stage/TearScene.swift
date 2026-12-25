import GlassKit
import SwiftUI

/// GlassTearOff: a round button pulls out of the field and melts back into it.
struct TearScene: View {
    let t: Double

    private var isTorn: Bool { (t >= 0.8 && t < 2.3) || t >= 3.1 }

    var body: some View {
        Zoomed(zoom: 3.6) {
            GlassTearOff(isTorn: isTorn) {
                HStack(spacing: 0) {
                    Sharp { zoom in
                        Text("Message").font(.system(size: 14 * zoom, weight: .medium)).opacity(0.6)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 16)
                .frame(width: 270, height: 38)
            } piece: {
                Sharp { Image(systemName: "arrow.down").font(.system(size: 15 * $0, weight: .semibold)) }
            }
            // At this size GlassKit's own melting leaves a visible point on the
            // piece at rest; Apple's settles into a circle.
            .environment(\.glassMeltStyle, .system)
        }
        .offset(y: 140)
    }
}
