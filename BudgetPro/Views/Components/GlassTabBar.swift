import SwiftUI

struct GlassTabBar: View {
    @Binding var selectedTab: AppViewModel.Tab
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false

    private let tabs = AppViewModel.Tab.allCases
    private let bounceSpring = Animation.interpolatingSpring(stiffness: 180, damping: 14)

    var body: some View {
        GeometryReader { geo in
            let tabWidth = geo.size.width / CGFloat(tabs.count)
            let selectedIndex = CGFloat(tabs.firstIndex(of: selectedTab) ?? 0)
            let indicatorX = selectedIndex * tabWidth + tabWidth / 2
            let circleSize: CGFloat = 52
            let scaleEffect: CGFloat = isDragging ? 1.25 : 1.0

            ZStack {
                // Liquid glass circle indicator
                Circle()
                    .fill(.white.opacity(0.12))
                    .overlay(
                        Circle().stroke(.white.opacity(0.08), lineWidth: 0.5)
                    )
                    .frame(width: circleSize, height: circleSize)
                    .scaleEffect(scaleEffect)
                    .animation(bounceSpring, value: isDragging)
                    .position(x: indicatorX + dragOffset, y: 28)

                // Tab items
                HStack(spacing: 0) {
                    ForEach(tabs, id: \.self) { tab in
                        VStack(spacing: 3) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: .medium))
                                .symbolVariant(selectedTab == tab ? .fill : .none)
                                .foregroundStyle(selectedTab == tab ? .blue : .white.opacity(0.7))

                            Text(tab.label)
                                .font(.system(size: 10, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .foregroundStyle(selectedTab == tab ? .blue : .white.opacity(0.5))
                        }
                        .frame(width: tabWidth, height: 48)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(bounceSpring) {
                                selectedTab = tab
                                dragOffset = 0
                            }
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            withAnimation(bounceSpring) {
                                isDragging = true
                            }
                        }
                        
                        let fingerX = max(tabWidth * 0.3, min(value.location.x, geo.size.width - tabWidth * 0.3))
                        let tabIndex = max(0, min(Int(fingerX / tabWidth), tabs.count - 1))
                        let nearestTab = tabs[tabIndex]
                        let tabCenter = CGFloat(tabIndex) * tabWidth + tabWidth / 2

                        if selectedTab != nearestTab {
                            withAnimation(bounceSpring) {
                                selectedTab = nearestTab
                            }
                        }
                        
                        // Stretch liquid organically based on finger drag offset from center
                        dragOffset = (fingerX - tabCenter) * 0.4
                    }
                    .onEnded { _ in
                        withAnimation(bounceSpring) {
                            isDragging = false
                            dragOffset = 0
                        }
                    }
            )
        }
        .frame(height: 56)
        .padding(.vertical, 4)
        .background(
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .opacity(0.85)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.03), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                Capsule()
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
