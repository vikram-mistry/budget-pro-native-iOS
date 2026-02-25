import SwiftUI
import Charts

struct MiniTrendWidget: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var animateProgress: CGFloat = 0.0

    private var dailyData: [Double] {
        vm.selectedDailySpendingData
    }

    private var cumulativeData: [(day: Int, total: Double)] {
        var cumulative = 0.0
        return dailyData.enumerated().map { (i, val) in
            cumulative += val
            return (i + 1, cumulative)
        }
    }

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Text("Spending Trend")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    if vm.selectedMonth != nil {
                        Text(vm.selectedMonthLabel)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.cyan.opacity(0.8))
                    }
                }

                if cumulativeData.isEmpty || cumulativeData.last?.total == 0 {
                    Text("No data yet")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary.opacity(0.6))
                        .frame(maxWidth: .infinity, minHeight: 60)
                } else {
                    Chart(cumulativeData, id: \.day) { point in
                        AreaMark(
                            x: .value("Day", point.day),
                            y: .value("Amount", point.total)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan.opacity(0.3), .cyan.opacity(0.05)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Day", point.day),
                            y: .value("Amount", point.total)
                        )
                        .foregroundStyle(.cyan)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .interpolationMethod(.catmullRom)
                    }
                    .chartYAxis(.hidden)
                    .chartXAxis(.hidden)
                    .frame(height: 60)
                    .mask(
                        GeometryReader { geo in
                            Rectangle()
                                .frame(width: geo.size.width * animateProgress)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    )
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            withAnimation(.easeOut(duration: 1.5)) {
                                animateProgress = 1.0
                            }
                        }
                    }
                    .onDisappear {
                        animateProgress = 0.0
                    }

                    // Budget line reference
                    if vm.settings.budgetMonthly > 0 {
                        HStack(spacing: 4) {
                            Rectangle().fill(.red.opacity(0.5)).frame(width: 12, height: 2)
                            Text("Budget: \(CurrencyFormatter.formatShort(vm.settings.budgetMonthly))")
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity)
        }
    }
}
