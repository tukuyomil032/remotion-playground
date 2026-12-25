import GlassKit
import SwiftUI

/// GlassBreadcrumbBar going deeper and back up, and a folder that dents under
/// a dropped file (glassDropDent).
struct CrumbScene: View {
    let t: Double

    private var path: [String] {
        switch t {
        case ..<0.7: ["Home"]
        case ..<1.5: ["Home", "Projects"]
        case ..<3.4: ["Home", "Projects", "Website"]
        default: ["Home", "Projects"]
        }
    }

    var body: some View {
        ZStack {
            folder.offset(x: 0, y: -30)
            file
            Zoomed(zoom: 3) {
                GlassBreadcrumbBar(
                    path: path, open: { _ in }, drop: { _, _ in false },
                    label: { depth, title in
                        Sharp { zoom in
                            HStack(spacing: 5 * zoom) {
                                Image(systemName: depth == 0 ? "house.fill" : "folder.fill")
                                Text(title)
                            }
                            .font(.system(size: 13 * zoom, weight: .semibold))
                        }
                    })
            }
            .offset(y: 215)
        }
    }

    private var folder: some View {
        Image(systemName: "folder.fill")
            .font(.system(size: 104))
            .foregroundStyle(.white)
            .frame(width: 230, height: 210)
            .glassSurface(RoundedRectangle(cornerRadius: 48, style: .continuous))
            .glassDropDent(isTargeted: t >= 2.25 && t < 2.85)
    }

    private var file: some View {
        let fly = ease(t, 1.55, 2.4)
        let sink = ease(t, 2.75, 3.05)
        return Image(systemName: "doc.fill")
            .font(.system(size: 78))
            .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.45))
            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
            .rotationEffect(.degrees(mix(14, -4, fly)))
            .scaleEffect(mix(1, 0.2, sink))
            .opacity(ease(t, 1.5, 1.75) * (1 - ease(t, 2.85, 3.05)))
            .offset(x: mix(470, 34, fly), y: mix(-60, 4, fly) - 70 * sin(fly * .pi))
    }
}
