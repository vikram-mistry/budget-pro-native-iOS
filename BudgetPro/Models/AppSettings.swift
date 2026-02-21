import Foundation
import SwiftData

@Model
final class AppSettings {
    var budgetMonthly: Double
    var monthStartDate: Int
    var faceIdEnabled: Bool
    var hideWidgetData: Bool
    var isDarkMode: Bool
    var isMasked: Bool

    init(
        budgetMonthly: Double = 50000,
        monthStartDate: Int = 1,
        faceIdEnabled: Bool = false,
        hideWidgetData: Bool = false,
        isDarkMode: Bool = true,
        isMasked: Bool = false
    ) {
        self.budgetMonthly = budgetMonthly
        self.monthStartDate = monthStartDate
        self.faceIdEnabled = faceIdEnabled
        self.hideWidgetData = hideWidgetData
        self.isDarkMode = isDarkMode
        self.isMasked = isMasked
    }
}
