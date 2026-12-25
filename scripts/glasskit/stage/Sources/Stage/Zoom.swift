import SwiftUI

extension EnvironmentValues {
    @Entry var zoom: CGFloat = 1
}

/// Shows real controls `zoom` times their size, with every proportion of the
/// glass (gaps, necks, stretch) as GlassKit draws it.
struct Zoomed<Content: View>: View {
    let zoom: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content.fixedSize().environment(\.zoom, zoom).scaleEffect(zoom)
    }
}

/// Lays `content` out at its size on film, then shrinks it into the control, so
/// text and symbols stay sharp when Zoomed enlarges the control again.
/// `content` gets the zoom to multiply its font size by.
struct Sharp<Content: View>: View {
    @Environment(\.zoom) private var zoom
    @ViewBuilder let content: (CGFloat) -> Content

    var body: some View {
        ShrinkLayout(zoom: zoom) {
            content(zoom).fixedSize().scaleEffect(1 / zoom)
        }
    }
}

private struct ShrinkLayout: Layout {
    let zoom: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let size = subviews[0].sizeThatFits(.unspecified)
        return CGSize(width: size.width / zoom, height: size.height / zoom)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
    }
}
