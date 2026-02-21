import SwiftUI
import Charts

struct CategoryPieChart: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var animateChart = false

    private var chartData: [(name: String, amount: Double, color: Color)] {
        let colors: [Color] = [.cyan, .pink, .orange, .purple, .mint, .yellow, .teal, .indigo]
        return vm.categorySpending
            .sorted { $0.value > $1.value }
            .prefix(8)
            .enumerated()
            .map { (i, kv) in (kv.key, kv.value, colors[i % colors.count]) }
    }

    private var monthLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM''yy"
        return formatter.string(from: Date())
    }

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Top Expenses (this cycle)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)

                if chartData.isEmpty {
                    Text("No data yet")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    HStack(spacing: 20) {
                        Chart(chartData, id: \.name) { cat in
                            SectorMark(
                                angle: .value("Amount", animateChart ? cat.amount : 0),
                                innerRadius: .ratio(0.5),
                                angularInset: 2
                            )
                            .foregroundStyle(cat.color.gradient)
                            .cornerRadius(6)
                        }
                        .rotationEffect(.degrees(animateChart ? 0 : -90))
                        .chartOverlay { _ in
                            Text(monthLabel)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 160, height: 160)

                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(chartData.prefix(6), id: \.name) { cat in
                                HStack(spacing: 6) {
                                    Circle().fill(cat.color).frame(width: 6, height: 6)
                                    Text(cat.name)
                                        .font(.system(size: 11))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(CurrencyFormatter.formatShort(cat.amount))
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(.easeOut(duration: 1.2)) {
                    animateChart = true
                }
            }
        }
        .onDisappear {
            animateChart = false
        }
    }
}
