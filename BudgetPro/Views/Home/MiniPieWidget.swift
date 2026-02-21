import SwiftUI
import Charts

struct MiniPieWidget: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var animateChart = false

    private var topCategories: [(name: String, amount: Double, color: Color)] {
        let spending = vm.categorySpending
            .sorted { $0.value > $1.value }
            .prefix(5)

        let colors: [Color] = [.cyan, .pink, .orange, .purple, .mint]
        return spending.enumerated().map { (i, kv) in
            (kv.key, kv.value, colors[i % colors.count])
        }
    }

    private var monthLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM''yy"
        return formatter.string(from: Date())
    }

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 12) {
            HStack(alignment: .top, spacing: 0) {
                // Left: Title and Legend
                VStack(alignment: .leading, spacing: 8) {
                    Text("Top\nExpense")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)

                    if topCategories.isEmpty {
                        Text("No spending yet")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary.opacity(0.6))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(topCategories.prefix(3), id: \.name) { (name, amount, color) in
                                HStack(spacing: 6) {
                                    Circle().fill(color).frame(width: 6, height: 6)
                                    Text(name)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                    Spacer(minLength: 0)
                }
                
                Spacer()

                // Right: Chart
                if !topCategories.isEmpty {
                    Chart(topCategories, id: \.name) { (name, amount, color) in
                        SectorMark(
                            angle: .value("Amount", animateChart ? amount : 0),
                            innerRadius: .ratio(0.6),
                            angularInset: 1.5
                        )
                        .foregroundStyle(color.gradient)
                        .cornerRadius(3)
                    }
                    .rotationEffect(.degrees(animateChart ? 0 : -90))
                    .chartOverlay { _ in
                        Text(monthLabel)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .chartLegend(.hidden)
                    .frame(width: 80, height: 80)
                    .padding(.trailing, 4)
                }
            }
            .frame(maxHeight: .infinity)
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
