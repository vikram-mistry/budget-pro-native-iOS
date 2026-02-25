import SwiftUI
import Charts

struct NetWorthCard: View {
    @EnvironmentObject private var vm: AppViewModel
    @Binding var showTooltip: Bool
    @State private var animateGraph = false

    /// Compute 6 months of cumulative assets data for decorative background
    private var assetsTrend: [Double] {
        let cal = Calendar.current
        let now = Date()
        var points: [Double] = []

        for i in (0..<6).reversed() {
            guard let monthDate = cal.date(byAdding: .month, value: -i, to: now) else { continue }
            let comps = cal.dateComponents([.year, .month], from: monthDate)

            var assets = 0.0
            for tx in vm.transactions {
                let txComps = cal.dateComponents([.year, .month], from: tx.date)
                // Sum income up to and including this month
                if txComps.year! < comps.year! ||
                   (txComps.year == comps.year && txComps.month! <= comps.month!) {
                    if tx.type == .income { assets += tx.amount }
                }
            }
            points.append(assets)
        }

        // If all zeros, return a nice wave shape for visual appeal
        if points.allSatisfy({ $0 == 0 }) {
            return [0.2, 0.5, 0.3, 0.7, 0.4, 0.6]
        }
        return points
    }

    var body: some View {
        GlassCard(cornerRadius: 24, padding: 20) {
            ZStack(alignment: .bottom) {
                // Decorative mint mountain graph background
                GeometryReader { geo in
                    NetWorthWaveShape(dataPoints: normalizedPoints)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.mint.opacity(animateGraph ? 0.30 : 0),
                                    Color.mint.opacity(animateGraph ? 0.12 : 0),
                                    Color.mint.opacity(animateGraph ? 0.03 : 0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: geo.size.height * 0.7)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                // Content
                VStack(spacing: 12) {
                    HStack {
                        Text("Net Worth")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.secondary)

                        Button { withAnimation(.spring) { showTooltip.toggle() } } label: {
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary.opacity(0.7))
                        }

                        Spacer()
                    }

                    Text(CurrencyFormatter.format(vm.netWorth, masked: vm.isMasked))
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(
                            vm.netWorth >= 0
                            ? LinearGradient(colors: [.white, .white], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [.red, .pink], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentTransition(.numericText())

                    if showTooltip {
                        VStack(alignment: .leading, spacing: 6) {
                            tooltipRow(label: "Assets", value: vm.totalAssets, color: .mint)
                            tooltipRow(label: "Liabilities", value: vm.totalLiabilities, color: .red)
                        }
                        .padding(12)
                        .background(Color.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    }
                }
            }
        }
        .padding(.horizontal)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(.easeOut(duration: 1.0)) {
                    animateGraph = true
                }
            }
        }
        .onDisappear {
            animateGraph = false
        }
    }

    private var normalizedPoints: [CGFloat] {
        let data = assetsTrend
        let minVal = data.min() ?? 0
        let maxVal = data.max() ?? 1
        let range = maxVal - minVal
        if range == 0 { return data.map { CGFloat($0) } }
        // Normalize to 0.15...0.95 range for good visual peaks and valleys
        return data.map { CGFloat(0.15 + 0.8 * (($0 - minVal) / range)) }
    }

    @ViewBuilder
    private func tooltipRow(label: String, value: Double, color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
            Spacer()
            Text(CurrencyFormatter.format(value, masked: vm.isMasked))
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.primary)
        }
    }
}

/// Custom wave/mountain shape for the background graph
struct NetWorthWaveShape: Shape {
    let dataPoints: [CGFloat]

    func path(in rect: CGRect) -> Path {
        guard dataPoints.count >= 2 else {
            return Path()
        }

        var path = Path()
        let stepX = rect.width / CGFloat(dataPoints.count - 1)

        path.move(to: CGPoint(x: 0, y: rect.height))

        // First point
        let firstY = rect.height * (1 - dataPoints[0])
        path.addLine(to: CGPoint(x: 0, y: firstY))

        // Smooth curve through points using quadratic bezier
        for i in 1..<dataPoints.count {
            let x = CGFloat(i) * stepX
            let y = rect.height * (1 - dataPoints[i])
            let prevX = CGFloat(i - 1) * stepX
            let prevY = rect.height * (1 - dataPoints[i - 1])
            let midX = (prevX + x) / 2

            path.addCurve(
                to: CGPoint(x: x, y: y),
                control1: CGPoint(x: midX, y: prevY),
                control2: CGPoint(x: midX, y: y)
            )
        }

        // Close path at the bottom
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()

        return path
    }
}
