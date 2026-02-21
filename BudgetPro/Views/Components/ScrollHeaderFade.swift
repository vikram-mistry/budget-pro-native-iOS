import SwiftUI

// MARK: - Scroll Offset Detection

struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ScrollOffsetDetector: View {
    var body: some View {
        GeometryReader { geo in
            Color.clear
                .preference(key: ScrollOffsetPreferenceKey.self,
                            value: geo.frame(in: .named("scroll")).minY)
        }
        .frame(height: 0)
    }
}

// MARK: - Header Fade Modifier

/// Fades the header's opacity as the user scrolls down,
/// similar to Apple Fitness app behavior.
struct HeaderFadeModifier: ViewModifier {
    let scrollOffset: CGFloat

    /// 0 = no scroll (fully visible), 1 = fully scrolled (faded)
    private var fadeProgress: Double {
        // Start fading after 20pt of scroll, fully faded at 120pt
        let raw = Double(min(max(-scrollOffset, 0), 120)) / 120.0
        return raw
    }

    /// Header opacity: 1.0 → 0.0 as user scrolls
    private var headerOpacity: Double {
        1.0 - fadeProgress
    }

    func body(content: Content) -> some View {
        content
            .opacity(headerOpacity)
            .allowsHitTesting(headerOpacity > 0.3) // disable touches when faded
    }
}

extension View {
    func headerFade(scrollOffset: CGFloat) -> some View {
        modifier(HeaderFadeModifier(scrollOffset: scrollOffset))
    }
}
