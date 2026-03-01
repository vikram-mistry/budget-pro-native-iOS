import SwiftUI
import Charts

struct MonthlyAnalyticsChart: View {
    @EnvironmentObject private var vm: AppViewModel

    @State private var animateChart = false

    private struct MonthData: Identifiable {
        let id = UUID()
        let month: String
        let income: Double
        let expense: Double
    }

    private var data: [MonthData] {
        let cal = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        var result: [MonthData] = []

        for i in (0..<6).reversed() {
            guard let monthDate = cal.date(byAdding: .month, value: -i, to: now) else { continue }
            let comps = cal.dateComponents([.year, .month], from: monthDate)
            let label = formatter.string(from: monthDate)

            var income = 0.0
            var expense = 0.0

            for tx in vm.transactions {
                let txComps = cal.dateComponents([.year, .month], from: tx.date)
                guard txComps.year == comps.year, txComps.month == comps.month else { continue }
                if tx.type == .income { income += tx.amount }
                else if tx.type == .expense { expense += tx.amount }
            }

            result.append(MonthData(month: label, income: income, expense: expense))
        }
        return result
    }

    private struct BarEntry: Identifiable {
        let id = UUID()
        let month: String
        let type: String
        let amount: Double
    }

    private var chartEntries: [BarEntry] {
        data.flatMap { d in
            [
                BarEntry(month: d.month, type: "Income", amount: animateChart ? d.income : 0),
                BarEntry(month: d.month, type: "Expense", amount: animateChart ? d.expense : 0)
            ]
        }
    }

    var body: some View {
        GlassCard(cornerRadius: 20, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Last 6-Month Info")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    Spacer()
                    HStack(spacing: 12) {
                        legendDot(color: .green, label: "Income")
                        legendDot(color: .red, label: "Expense")
                    }
                }

                if data.allSatisfy({ $0.income == 0 && $0.expense == 0 }) {
                    Text("No data yet")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 140)
                } else {
                    Chart(chartEntries) { entry in
                        BarMark(
                            x: .value("Month", entry.month),
                            y: .value("Amount", entry.amount)
                        )
                        .foregroundStyle(entry.type == "Income" ? Color.green.gradient : Color.red.gradient)
                        .cornerRadius(4)
                        .position(by: .value("Type", entry.type))
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            AxisValueLabel {
                                if let v = value.as(Double.self) {
                                    Text(FinancialEngine.formatAxisAmount(v))
                                        .font(.system(size: 9))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks { value in
                            AxisValueLabel()
                                .font(.system(size: 10))
                                .foregroundStyle(Color.secondary)
                        }
                    }
                    .frame(height: 160)
                }
            }
        }
        .padding(.horizontal)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(.easeOut(duration: 0.8)) {
                    animateChart = true
                }
            }
        }
        .onDisappear {
            animateChart = false
        }
    }

    @ViewBuilder
    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
    }
}
