import SwiftUI
import Charts

struct SpendingLineChart: View {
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
        GlassCard(cornerRadius: 20, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Expense vs Budget")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    if vm.selectedMonth != nil {
                        Text(vm.selectedMonthLabel)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.cyan.opacity(0.8))
                    }
                    Spacer()
                }

                if cumulativeData.isEmpty || cumulativeData.last?.total == 0 {
                    Text("No spending data yet")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    ZStack {
                        // Background chart: Holds axes, grid, and static budget line
                        Chart {
                            ForEach(cumulativeData, id: \.day) { point in
                                LineMark(
                                    x: .value("Day", point.day),
                                    y: .value("Amount", point.total)
                                )
                                .foregroundStyle(.clear) // invisible line forces exact identical layout limits
                                .interpolationMethod(.catmullRom)
                            }
                            
                            // Visible budget line always shown statically
                            if vm.settings.budgetMonthly > 0 {
                                RuleMark(y: .value("Budget", vm.settings.budgetMonthly))
                                    .foregroundStyle(.red.opacity(0.5))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 3]))
                                    .annotation(position: .top, alignment: .trailing) {
                                        Text("Budget")
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundColor(.red.opacity(0.7))
                                    }
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { value in
                                AxisValueLabel {
                                    if let val = value.as(Double.self) {
                                        Text(FinancialEngine.formatAxisAmount(val))
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                AxisValueLabel {
                                    if let day = value.as(Int.self), day < cumulativeData.count {
                                        Text("D\(day)")
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                        .chartXScale(domain: 1...max(cumulativeData.count, 1))
                        
                        // Foreground chart: Contains only the animated line and area
                        Chart {
                            ForEach(cumulativeData, id: \.day) { point in
                                AreaMark(
                                    x: .value("Day", point.day),
                                    y: .value("Amount", point.total)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.cyan.opacity(0.3), .cyan.opacity(0.02)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .interpolationMethod(.catmullRom)

                                LineMark(
                                    x: .value("Day", point.day),
                                    y: .value("Amount", point.total)
                                )
                                .foregroundStyle(
                                    LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing)
                                )
                                .lineStyle(StrokeStyle(lineWidth: 2.5))
                                .interpolationMethod(.catmullRom)
                            }
                            
                            // Invisible budget line for layout syncing
                            if vm.settings.budgetMonthly > 0 {
                                RuleMark(y: .value("Budget", vm.settings.budgetMonthly))
                                    .foregroundStyle(.clear)
                                    .annotation(position: .top, alignment: .trailing) {
                                        Text("Budget")
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundColor(.clear)
                                    }
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0))
                                AxisTick(stroke: StrokeStyle(lineWidth: 0))
                                AxisValueLabel {
                                    if let val = value.as(Double.self) {
                                        Text(FinancialEngine.formatAxisAmount(val))
                                            .font(.system(size: 9))
                                            .foregroundColor(.clear) // Ensure identical spacing
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0))
                                AxisTick(stroke: StrokeStyle(lineWidth: 0))
                                AxisValueLabel {
                                    if let day = value.as(Int.self), day < cumulativeData.count {
                                        Text("D\(day)")
                                            .font(.system(size: 9))
                                            .foregroundColor(.clear) // Ensure identical spacing
                                    }
                                }
                            }
                        }
                        .chartXScale(domain: 1...max(cumulativeData.count, 1))
                        .mask(
                            GeometryReader { geo in
                                Rectangle()
                                    .frame(width: geo.size.width * animateProgress)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        )
                    }
                    .frame(height: 180)
                    .padding(.bottom, 20)
                    .contentShape(Rectangle())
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
                }
                Spacer(minLength: 0)
            }
        }
    }
}
