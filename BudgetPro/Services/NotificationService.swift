import Foundation
import UserNotifications

final class NotificationService {

    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    static func scheduleBillReminder(id: String, title: String, body: String, dueDay: Int) {
        let center = UNUserNotificationCenter.current()

        // Remove existing
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        // Schedule 2 days before due
        var dateComponents = DateComponents()
        dateComponents.day = max(1, dueDay - 2)
        dateComponents.hour = 9

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        center.add(request) { error in
            if let error { print("Notification error: \(error)") }
        }
    }

    static func cancelNotification(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    static func scheduleAllReminders(rules: [RecurringRule], accounts: [Account]) {
        // Daily expense reminder at 10 PM
        scheduleDailyExpenseReminder()

        // Loan milestone notifications
        for account in accounts where account.type == .loan {
            scheduleLoanMilestones(account: account)
        }

        // Recurring rules
        for rule in rules {
            guard !rule.isPaidThisCycle else { continue }
            let isIncome = rule.type == .income
            let emoji = isIncome ? "✓" : "⚠️"
            scheduleBillReminder(
                id: "rule-\(rule.id.uuidString)",
                title: "\(emoji) \(rule.displayTitle) due soon",
                body: "Due on \(rule.dueDay)\(FinancialEngine.ordinalSuffix(rule.dueDay)) • ₹\(Int(rule.amount))",
                dueDay: rule.dueDay
            )
        }

        // CC due dates
        for account in accounts where account.isCredit && account.balance > 0 {
            if let dueDay = account.dueDay {
                scheduleBillReminder(
                    id: "cc-\(account.name)",
                    title: "💳 \(account.name) Bill Due",
                    body: "Outstanding: ₹\(Int(account.balance)) — Due \(dueDay)\(FinancialEngine.ordinalSuffix(dueDay))",
                    dueDay: dueDay
                )
            }
        }
    }

    static func scheduleDailyExpenseReminder() {
        let center = UNUserNotificationCenter.current()
        let id = "daily-expense-reminder"

        // Remove existing
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "📝 Add Today's Expenses"
        content.body = "Don't forget to log your spending for today!"
        content.sound = .default

        // Schedule daily at 10:00 PM
        var dateComponents = DateComponents()
        dateComponents.hour = 22
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        center.add(request) { error in
            if let error { print("Daily reminder error: \(error)") }
        }
    }

    static func scheduleLoanMilestones(account: Account) {
        let center = UNUserNotificationCenter.current()
        guard account.initialOutstandingBalance > 0 else { return }

        let progress = FinancialEngine.loanProgress(
            initial: account.initialOutstandingBalance,
            current: account.outstandingBalance
        )

        let milestones: [(Double, String)] = [
            (25, "🥉 25% of \(account.name) repaid!"),
            (50, "🥈 50% of \(account.name) repaid! Halfway there!"),
            (75, "🥇 75% of \(account.name) repaid! Almost done!")
        ]

        for (threshold, title) in milestones {
            let id = "loan-milestone-\(account.name)-\(Int(threshold))"
            if progress.repaidPercent >= threshold {
                // Fire immediately (one-time)
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = "Outstanding: ₹\(Int(account.outstandingBalance))"
                content.sound = .default

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
                let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
                center.add(request, withCompletionHandler: nil)
            } else {
                center.removePendingNotificationRequests(withIdentifiers: [id])
            }
        }
    }
}
