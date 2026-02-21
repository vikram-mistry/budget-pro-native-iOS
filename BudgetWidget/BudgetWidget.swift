import WidgetKit
import SwiftUI

struct BudgetData: Codable {
    let expense: Double
    let income: Double
    let budget: Double
    let cycleLabel: String
    let hideData: Bool
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), data: BudgetData(expense: 15000, income: 45000, budget: 30000, cycleLabel: "1 Jan - 1 Feb", hideData: false))
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        // Preview Data
        let entry = SimpleEntry(date: Date(), data: BudgetData(expense: 12450, income: 60000, budget: 30000, cycleLabel: "1 Jan - 1 Feb", hideData: false))
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        var entries: [SimpleEntry] = []

        // Read from App Group
        let userDefaults = UserDefaults(suiteName: "group.com.budgetpro.data")
        let jsonString = userDefaults?.string(forKey: "widgetData")
        var budgetData = BudgetData(expense: 0, income: 0, budget: 0, cycleLabel: "", hideData: false)

        if let json = jsonString, let data = json.data(using: .utf8) {
            if let decoded = try? JSONDecoder().decode(BudgetData.self, from: data) {
                budgetData = decoded
            }
        }

        let currentDate = Date()
        // Provide timeline for next hour
        let entry = SimpleEntry(date: currentDate, data: budgetData)
        entries.append(entry)

        let timeline = Timeline(entries: entries, policy: .after(currentDate.addingTimeInterval(3600))) // Refresh every hour
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let data: BudgetData
}

struct BudgetWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Group {
            if entry.data.hideData {
                 hiddenView
            } else {
                 contentView
            }
        }
        .containerBackground(for: .widget) {
            if entry.data.hideData {
                LinearGradient(colors: [.black, .gray.opacity(0.3)], startPoint: .top, endPoint: .bottom)
            } else {
                LinearGradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.1), Color(red: 0.1, green: 0.1, blue: 0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }

    var hiddenView: some View {
        VStack {
            Image(systemName: "eye.slash.fill")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("Hidden")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    var contentView: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                Text("Budget Pro")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing))
                Spacer()
                if family == .systemMedium {
                     Text(entry.data.cycleLabel)
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }

            // Progress
            if entry.data.budget > 0 {
                let progress = min(entry.data.expense / entry.data.budget, 1.0)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.1)).frame(height: 6)
                        Capsule().fill(
                            LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: max(geo.size.width * progress, 6), height: 6)
                    }
                }
                .frame(height: 6)
            }

            Spacer()

            // Stats
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Spent")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.secondary)
                    Text("₹\(Int(entry.data.expense))")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .minimumScaleFactor(0.8)
                }
                Spacer()
                if family == .systemMedium {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Remaining")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.secondary)
                        let remaining = max(0, entry.data.budget - entry.data.expense)
                        Text("₹\(Int(remaining))")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.mint)
                    }
                }
            }
        }
        .padding()
    }
}

@main
struct BudgetWidget: Widget {
    let kind: String = "BudgetWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            BudgetWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Budget Pro")
        .description("Track your monthly spending.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
