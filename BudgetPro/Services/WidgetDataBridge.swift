import Foundation
import WidgetKit

/// Syncs data to WidgetKit via App Groups shared UserDefaults
final class WidgetDataBridge {
    static let suiteName = "group.com.budgetpro.data"
    static let key = "widgetData"

    struct WidgetPayload: Codable {
        let expense: Double
        let income: Double
        let budget: Double
        let cycleLabel: String
        let hideData: Bool
    }

    static func sync(expense: Double, income: Double, budget: Double, cycleLabel: String, hideData: Bool) {
        let payload = WidgetPayload(
            expense: expense,
            income: income,
            budget: budget,
            cycleLabel: cycleLabel,
            hideData: hideData
        )

        guard let data = try? JSONEncoder().encode(payload),
              let jsonStr = String(data: data, encoding: .utf8),
              let userDefaults = UserDefaults(suiteName: suiteName)
        else { return }

        userDefaults.set(jsonStr, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
