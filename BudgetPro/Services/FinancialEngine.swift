import Foundation
import SwiftData

/// Core financial calculation engine — exact port of JS logic
final class FinancialEngine {

    // MARK: - Cycle Date Calculations

    /// Get the start and end dates for the current billing cycle
    static func getMonthCycleDates(monthStartDate: Int) -> (start: Date, end: Date) {
        return getCycleDates(for: Date(), monthStartDate: monthStartDate)
    }

    /// Get cycle dates for an arbitrary reference date
    static func getCycleDates(for referenceDate: Date, monthStartDate: Int) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let today = cal.component(.day, from: referenceDate)

        var startComponents = cal.dateComponents([.year, .month], from: referenceDate)
        var endComponents = startComponents

        if today >= monthStartDate {
            startComponents.day = monthStartDate
            endComponents.month = (endComponents.month ?? 1) + 1
            endComponents.day = monthStartDate - 1
        } else {
            startComponents.month = (startComponents.month ?? 1) - 1
            startComponents.day = monthStartDate
            endComponents.day = monthStartDate - 1
        }

        let start = cal.date(from: startComponents) ?? referenceDate
        let end = cal.date(from: endComponents) ?? referenceDate
        return (start, end)
    }

    /// Check if a date is within given cycle bounds
    static func isInCycle(_ date: Date, cycleStart: Date, cycleEnd: Date) -> Bool {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        return dayStart >= cal.startOfDay(for: cycleStart) && dayStart <= cal.startOfDay(for: cycleEnd)
    }

    /// Check if a date is in the current billing cycle
    static func isInCurrentCycle(_ date: Date, monthStartDate: Int) -> Bool {
        let (start, end) = getMonthCycleDates(monthStartDate: monthStartDate)
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let cycleStart = cal.startOfDay(for: start)
        let cycleEnd = cal.startOfDay(for: end)
        return dayStart >= cycleStart && dayStart <= cycleEnd
    }

    /// Get previous cycle dates
    static func getPreviousCycleDates(monthStartDate: Int) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let (currentStart, _) = getMonthCycleDates(monthStartDate: monthStartDate)
        let prevEnd = cal.date(byAdding: .day, value: -1, to: currentStart) ?? currentStart
        var startComponents = cal.dateComponents([.year, .month], from: prevEnd)
        startComponents.day = monthStartDate
        // Go back one more month for start
        startComponents.month = (startComponents.month ?? 1) - 1
        if cal.component(.day, from: prevEnd) < monthStartDate {
            startComponents.month = (startComponents.month ?? 1) - 1
        }
        let prevStart = cal.date(from: startComponents) ?? prevEnd
        return (prevStart, prevEnd)
    }

    /// Check if a date is in the previous billing cycle
    static func isInPreviousCycle(_ date: Date, monthStartDate: Int) -> Bool {
        let (start, end) = getPreviousCycleDates(monthStartDate: monthStartDate)
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        return dayStart >= cal.startOfDay(for: start) && dayStart <= cal.startOfDay(for: end)
    }

    /// Check if a due day is within the next 7 days
    static func isDueSoon(dueDay: Int) -> Bool {
        let cal = Calendar.current
        let today = cal.component(.day, from: Date())
        let daysInMonth = cal.range(of: .day, in: .month, for: Date())?.count ?? 30
        var diff = dueDay - today
        if diff < 0 { diff += daysInMonth }
        return diff >= 0 && diff <= 7
    }

    // MARK: - Balance Calculations

    /// Recalculate all account balances from transaction history
    /// For loan accounts, EMI transfers are split into principal + interest
    /// Only the principal portion reduces the outstanding balance
    static func recalcAccounts(accounts: [Account], transactions: [Transaction], loanRateChanges: [LoanRateChange] = []) {
        // Zero all balances
        for account in accounts {
            account.balance = account.initialBalance
            if account.type == .loan {
                account.outstandingBalance = account.initialOutstandingBalance
            }
        }

        // Replay transactions sorted by date
        let sorted = transactions.sorted { $0.date < $1.date }
        let accountMap = Dictionary(uniqueKeysWithValues: accounts.map { ($0.name, $0) })

        // Group rate changes by loan account name (sorted by date)
        let rateChangesByLoan = Dictionary(grouping: loanRateChanges) { $0.loanAccountName }
            .mapValues { $0.sorted { $0.effectiveDate < $1.effectiveDate } }

        for tx in sorted {
            if tx.type == .transfer {
                // Transfer logic — exact port from JS
                if let fromAcc = tx.fromAccount, let from = accountMap[fromAcc] {
                    if from.type == .loan {
                        // From Loan: disbursement increases outstanding
                        from.outstandingBalance += tx.amount
                    } else {
                        // From Credit: debt increases. From Bank: asset decreases.
                        from.balance += (from.isCredit ? 1 : -1) * tx.amount
                    }
                }
                if let toAcc = tx.toAccount, let to = accountMap[toAcc] {
                    if to.type == .loan {
                        // Determine if this is a prepayment (full amount → principal)
                        // or an EMI payment (split into principal + interest)
                        let isPrepayment = tx.category.lowercased().contains("prepay")

                        if isPrepayment {
                            // Prepayment: entire amount reduces outstanding
                            to.outstandingBalance -= tx.amount
                        } else {
                            // EMI: split into principal and interest
                            // Only principal reduces outstanding; interest goes to bank
                            let roi = activeRate(for: to, at: tx.date, rateChanges: rateChangesByLoan[to.name] ?? [])
                            let cal = Calendar.current
                            let year = cal.component(.year, from: tx.date)
                            let daysInMonth = cal.range(of: .day, in: .month, for: tx.date)?.count ?? 30
                            let daysInYear = isLeapYear(year) ? 366 : 365
                            let monthInterest = monthlyInterestDailyReducing(
                                outstanding: to.outstandingBalance,
                                roi: roi,
                                daysInMonth: daysInMonth,
                                daysInYear: daysInYear
                            )
                            let principalPaid = max(0, tx.amount - monthInterest)
                            to.outstandingBalance -= principalPaid
                        }
                    } else {
                        // To Credit: debt decreases (paying bill). To Bank: asset increases.
                        to.balance += (to.isCredit ? -1 : 1) * tx.amount
                    }
                }
            } else if let accName = tx.account, let acc = accountMap[accName] {
                if acc.isCredit {
                    // Credit Card: Expense increases debt (+), Income (refund) decreases debt (-)
                    acc.balance += (tx.type == .expense ? 1 : -1) * tx.amount
                } else {
                    // Bank/Cash: Expense decreases asset (-), Income increases asset (+)
                    acc.balance += (tx.type == .income ? 1 : -1) * tx.amount
                }
            }
        }
    }

    /// Get the active interest rate for a loan at a given date
    private static func activeRate(for account: Account, at date: Date, rateChanges: [LoanRateChange]) -> Double {
        // Find the most recent rate change on or before this date
        var rate = account.roi // default to account's stored rate
        // If we have the loan start date, use the initial roi as the base
        // Rate changes override the rate from their effective date onwards
        for change in rateChanges {
            if change.effectiveDate <= date {
                rate = change.newRate
            } else {
                break
            }
        }
        return rate
    }

    /// Net worth = sum of asset accounts - sum of credit card debt - loan outstanding
    static func netWorth(accounts: [Account]) -> Double {
        var total = 0.0
        for account in accounts {
            if account.isCredit {
                total -= account.balance // CC balance is debt
            } else if account.type == .loan {
                total -= account.outstandingBalance // Loan outstanding is liability
            } else {
                total += account.balance
            }
        }
        return total
    }

    /// Total assets
    static func totalAssets(accounts: [Account]) -> Double {
        accounts.filter { $0.isAsset }.reduce(0) { $0 + $1.balance }
    }

    /// Total liabilities (CC outstanding + loan outstanding)
    static func totalLiabilities(accounts: [Account]) -> Double {
        var total = 0.0
        for account in accounts {
            if account.isCredit {
                total += max(0, account.balance)
            } else if account.type == .loan {
                total += account.outstandingBalance
            }
        }
        return total
    }

    // MARK: - Spending Calculations

    /// Monthly expense in current cycle — accrual basis (includes all expenses, ignores transfers)
    static func monthlyExpense(transactions: [Transaction], accounts: [Account], monthStartDate: Int) -> Double {
        let (start, end) = getMonthCycleDates(monthStartDate: monthStartDate)
        return monthlyExpense(transactions: transactions, accounts: accounts, cycleStart: start, cycleEnd: end)
    }

    /// Monthly expense for given cycle
    static func monthlyExpense(transactions: [Transaction], accounts: [Account], cycleStart: Date, cycleEnd: Date) -> Double {
        var total = 0.0
        for tx in transactions {
            guard isInCycle(tx.date, cycleStart: cycleStart, cycleEnd: cycleEnd) else { continue }
            if tx.type == .expense {
                total += tx.amount
            }
        }
        return total
    }

    /// Monthly income in current cycle
    static func monthlyIncome(transactions: [Transaction], monthStartDate: Int) -> Double {
        let (start, end) = getMonthCycleDates(monthStartDate: monthStartDate)
        return monthlyIncome(transactions: transactions, cycleStart: start, cycleEnd: end)
    }

    /// Monthly income for given cycle
    static func monthlyIncome(transactions: [Transaction], cycleStart: Date, cycleEnd: Date) -> Double {
        transactions.filter { isInCycle($0.date, cycleStart: cycleStart, cycleEnd: cycleEnd) && $0.type == .income }
            .reduce(0) { $0 + $1.amount }
    }

    /// Category spending breakdown for current cycle
    static func categorySpending(transactions: [Transaction], accounts: [Account], monthStartDate: Int) -> [String: Double] {
        let (start, end) = getMonthCycleDates(monthStartDate: monthStartDate)
        return categorySpending(transactions: transactions, accounts: accounts, cycleStart: start, cycleEnd: end)
    }

    /// Category spending breakdown for given cycle
    static func categorySpending(transactions: [Transaction], accounts: [Account], cycleStart: Date, cycleEnd: Date) -> [String: Double] {
        var spending: [String: Double] = [:]
        for tx in transactions {
            guard isInCycle(tx.date, cycleStart: cycleStart, cycleEnd: cycleEnd) else { continue }
            if tx.type == .expense {
                spending[tx.category, default: 0] += tx.amount
            }
        }
        return spending
    }

    // MARK: - Running Balances

    /// Compute running balance per transaction (for log display)
    static func computeRunningBalances(transactions: [Transaction], accounts: [Account]) -> [UUID: [String: Double]] {
        let sorted = transactions.sorted { $0.date < $1.date }
        var balances = Dictionary(uniqueKeysWithValues: accounts.map { ($0.name, $0.initialBalance) })
        var result: [UUID: [String: Double]] = [:]

        for tx in sorted {
            if tx.type == .transfer {
                if let from = tx.fromAccount {
                    let acc = accounts.first(where: { $0.name == from })
                    if acc?.type == .loan {
                        // Loan disbursement — not tracked in running balances
                    } else {
                        let isCC = acc?.isCredit ?? false
                        balances[from, default: 0] += (isCC ? 1 : -1) * tx.amount
                    }
                }
                if let to = tx.toAccount {
                    let acc = accounts.first(where: { $0.name == to })
                    if acc?.type == .loan {
                        // Loan payment — not tracked in running balances
                    } else {
                        let isCC = acc?.isCredit ?? false
                        balances[to, default: 0] += (isCC ? -1 : 1) * tx.amount
                    }
                }
            } else if let accName = tx.account {
                let isCC = accounts.first(where: { $0.name == accName })?.isCredit ?? false
                if isCC {
                    balances[accName, default: 0] += (tx.type == .expense ? 1 : -1) * tx.amount
                } else {
                    balances[accName, default: 0] += (tx.type == .income ? 1 : -1) * tx.amount
                }
            }
            result[tx.id] = balances
        }
        return result
    }

    // MARK: - Spending Graph Data

    /// Daily spending totals for cumulative chart (current cycle)
    static func dailySpendingData(transactions: [Transaction], accounts: [Account], monthStartDate: Int) -> [Double] {
        let (start, end) = getMonthCycleDates(monthStartDate: monthStartDate)
        return dailySpendingData(transactions: transactions, accounts: accounts, cycleStart: start, cycleEnd: end)
    }

    /// Daily spending totals for cumulative chart (given cycle)
    static func dailySpendingData(transactions: [Transaction], accounts: [Account], cycleStart: Date, cycleEnd: Date) -> [Double] {
        let cal = Calendar.current
        let daysInCycle = cal.dateComponents([.day], from: cycleStart, to: cycleEnd).day! + 1
        var dailyTotals = Array(repeating: 0.0, count: max(daysInCycle, 1))
        let accountMap = Dictionary(uniqueKeysWithValues: accounts.map { ($0.name, $0) })

        for tx in transactions {
            guard isInCycle(tx.date, cycleStart: cycleStart, cycleEnd: cycleEnd) else { continue }
            let isCC = tx.account.flatMap { accountMap[$0]?.isCredit } ?? false

            var shouldCount = false
            if tx.type == .expense && !isCC { shouldCount = true }
            if tx.type == .transfer, let from = tx.fromAccount, let to = tx.toAccount {
                let fromIsCC = accountMap[from]?.isCredit ?? false
                let toIsCC = accountMap[to]?.isCredit ?? false
                if !fromIsCC && toIsCC { shouldCount = true }
            }

            if shouldCount {
                let dayIndex = cal.dateComponents([.day], from: cycleStart, to: tx.date).day ?? 0
                if dayIndex >= 0 && dayIndex < daysInCycle {
                    dailyTotals[dayIndex] += tx.amount
                }
            }
        }
        return dailyTotals
    }

    // MARK: - Formatters

    static func formatAxisAmount(_ val: Double) -> String {
        if val >= 100_000 { return String(format: "%.1fL", val / 100_000) }
        if val >= 1_000 { return String(format: "%.0fk", val / 1_000) }
        return String(format: "%.0f", val)
    }

    static func ordinalSuffix(_ day: Int) -> String {
        let teens = (11...13).contains(day % 100)
        switch day % 10 {
        case 1 where !teens: return "st"
        case 2 where !teens: return "nd"
        case 3 where !teens: return "rd"
        default: return "th"
        }
    }

    // MARK: - Loan Calculations

    /// Standard EMI formula: P × r × (1+r)^n / ((1+r)^n - 1)
    static func calculateEMI(principal: Double, annualRate: Double, tenureMonths: Int) -> Double {
        guard principal > 0, annualRate > 0, tenureMonths > 0 else { return 0 }
        let r = annualRate / 12.0 / 100.0
        let n = Double(tenureMonths)
        let factor = pow(1 + r, n)
        return principal * r * factor / (factor - 1)
    }

    /// Remaining tenure (months) using inverse EMI formula:
    /// n = -log(1 - P×r / EMI) / log(1 + r)
    /// Dynamically reflects rate changes and prepayments
    static func remainingTenureMonths(outstanding: Double, annualRate: Double, emi: Double) -> Int {
        guard outstanding > 0, annualRate > 0, emi > 0 else { return 0 }
        let r = annualRate / 12.0 / 100.0
        let monthlyInterest = outstanding * r
        // If EMI doesn't cover interest, loan is perpetual
        guard emi > monthlyInterest else { return 999 }
        let n = -log(1 - (outstanding * r / emi)) / log(1 + r)
        return max(0, Int(ceil(n)))
    }

    /// SBI daily reducing balance: daysInMonth × outstanding × ROI / (daysInYear × 100)
    static func monthlyInterestDailyReducing(outstanding: Double, roi: Double, daysInMonth: Int, daysInYear: Int) -> Double {
        return Double(daysInMonth) * outstanding * roi / (Double(daysInYear) * 100.0)
    }

    /// Whether a given year is a leap year
    static func isLeapYear(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    /// Month-by-month amortization using SBI daily reducing balance formula
    /// Supports floating rate via rateChanges (sorted by effectiveDate)
    struct AmortizationEntry {
        let month: Int
        let date: Date
        let emi: Double
        let principal: Double
        let interest: Double
        let outstanding: Double
        let rate: Double
    }

    static func amortizationSchedule(
        loanStartDate: Date,
        initialPrincipal: Double,
        initialRate: Double,
        emi: Double,
        tenureMonths: Int,
        rateChanges: [LoanRateChange] = []
    ) -> [AmortizationEntry] {
        let cal = Calendar.current
        var entries: [AmortizationEntry] = []
        var outstanding = initialPrincipal
        var currentRate = initialRate
        let sortedChanges = rateChanges.sorted { $0.effectiveDate < $1.effectiveDate }

        for month in 1...tenureMonths {
            guard outstanding > 0 else { break }

            guard let monthDate = cal.date(byAdding: .month, value: month, to: loanStartDate) else { break }

            // Check for rate change
            for change in sortedChanges {
                if change.effectiveDate <= monthDate && change.newRate != currentRate {
                    currentRate = change.newRate
                }
            }

            let year = cal.component(.year, from: monthDate)
            let daysInMonth = cal.range(of: .day, in: .month, for: monthDate)?.count ?? 30
            let daysInYear = isLeapYear(year) ? 366 : 365

            let interest = monthlyInterestDailyReducing(
                outstanding: outstanding, roi: currentRate,
                daysInMonth: daysInMonth, daysInYear: daysInYear
            )

            let principalPaid = min(emi - interest, outstanding)
            outstanding = max(0, outstanding - principalPaid)

            entries.append(AmortizationEntry(
                month: month, date: monthDate, emi: emi,
                principal: principalPaid, interest: interest,
                outstanding: outstanding, rate: currentRate
            ))
        }

        return entries
    }

    /// Loan progress: how much has been repaid
    static func loanProgress(initial: Double, current: Double) -> (repaidPercent: Double, repaidAmount: Double) {
        guard initial > 0 else { return (0, 0) }
        let repaid = max(0, initial - current)
        return (repaid / initial * 100, repaid)
    }

    /// Prepayment impact: what happens if you pay extra
    static func prepaymentImpact(
        outstanding: Double, annualRate: Double, currentEMI: Double, prepayAmount: Double
    ) -> (newTenureMonths: Int, monthsSaved: Int, interestSaved: Double, newEMI: Double) {
        guard outstanding > 0, annualRate > 0, currentEMI > 0, prepayAmount > 0 else {
            return (0, 0, 0, 0)
        }

        let newOutstanding = max(0, outstanding - prepayAmount)

        // Calculate remaining tenure without prepayment
        let oldTenure = remainingTenure(outstanding: outstanding, rate: annualRate, emi: currentEMI)

        // Option 1: Keep EMI same, reduce tenure
        let newTenure = remainingTenure(outstanding: newOutstanding, rate: annualRate, emi: currentEMI)
        let monthsSaved = oldTenure - newTenure

        // Total interest without prepayment
        let totalInterestOld = (currentEMI * Double(oldTenure)) - outstanding
        // Total interest with prepayment (same EMI, reduced tenure)
        let totalInterestNew = (currentEMI * Double(newTenure)) - newOutstanding
        let interestSaved = max(0, totalInterestOld - totalInterestNew)

        // Option 2: Keep tenure same, reduce EMI
        let newEMI = calculateEMI(principal: newOutstanding, annualRate: annualRate, tenureMonths: oldTenure)

        return (newTenure, monthsSaved, interestSaved, newEMI)
    }

    /// Calculate remaining months to pay off with given EMI
    private static func remainingTenure(outstanding: Double, rate: Double, emi: Double) -> Int {
        guard outstanding > 0, rate > 0, emi > 0 else { return 0 }
        let r = rate / 12.0 / 100.0
        let monthlyInterest = outstanding * r
        if emi <= monthlyInterest { return 999 } // EMI too low to ever pay off
        let n = log(emi / (emi - outstanding * r)) / log(1 + r)
        return max(1, Int(ceil(n)))
    }

    /// Estimated payoff date
    static func estimatedPayoffDate(outstanding: Double, annualRate: Double, emi: Double) -> Date? {
        let months = remainingTenure(outstanding: outstanding, rate: annualRate, emi: emi)
        guard months < 999 else { return nil }
        return Calendar.current.date(byAdding: .month, value: months, to: Date())
    }

    /// Current month's interest/principal split for a loan
    static func currentMonthSplit(outstanding: Double, roi: Double, emi: Double) -> (principal: Double, interest: Double) {
        let cal = Calendar.current
        let now = Date()
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let year = cal.component(.year, from: now)
        let daysInYear = isLeapYear(year) ? 366 : 365

        let interest = monthlyInterestDailyReducing(outstanding: outstanding, roi: roi, daysInMonth: daysInMonth, daysInYear: daysInYear)
        let principal = max(0, emi - interest)
        return (principal, interest)
    }
}
