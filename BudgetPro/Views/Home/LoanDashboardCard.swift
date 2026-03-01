import SwiftUI

struct LoanDashboardCard: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var expanded = true
    @State private var animateProgress = false
    @State private var showAmortization: Account? = nil
    @State private var showPrepaySimulator: Account? = nil
    @State private var showAddRateChange: Account? = nil
    @State private var showBackfill: Account? = nil
    @State private var backfillSourceAccount = ""
    @State private var backfillResult: Int? = nil
    @State private var showBackfillAlert = false

    var body: some View {
        if !vm.loanAccounts.isEmpty {
            GlassCard(cornerRadius: 20, padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    // Header
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            expanded.toggle()
                        }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "building.columns.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.cyan)
                                Text("Loan Analytics")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                                .rotationEffect(.degrees(expanded ? 0 : -90))
                        }
                    }

                    if expanded {
                        ForEach(vm.loanAccounts, id: \.name) { account in
                            loanSection(account)
                        }
                    }
                }
            }
            .padding(.horizontal)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.easeOut(duration: 1.0)) {
                        animateProgress = true
                    }
                }
            }
            .onDisappear { animateProgress = false }
            .sheet(item: $showAmortization) { account in
                AmortizationScheduleSheet(account: account)
                    .environmentObject(vm)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(item: $showPrepaySimulator) { account in
                PrepaymentSimulatorSheet(account: account)
                    .environmentObject(vm)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .sheet(item: $showAddRateChange) { account in
                AddRateChangeSheet(account: account)
                    .environmentObject(vm)
                    .presentationDetents([.fraction(0.4)])
                    .presentationDragIndicator(.visible)
            }
            .sheet(item: $showBackfill) { account in
                BackfillEMISheet(account: account, sourceAccount: $backfillSourceAccount) {
                    let count = vm.backfillEMIPayments(loanAccount: account, fromAccountName: backfillSourceAccount)
                    backfillResult = count
                    showBackfill = nil
                    vm.loadData()
                    showBackfillAlert = true
                }
                .environmentObject(vm)
                .presentationDetents([.fraction(0.4)])
                .presentationDragIndicator(.visible)
            }
            .alert("Backfill Complete", isPresented: $showBackfillAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("\(backfillResult ?? 0) EMI transactions created. Balances recalculated.")
            }
        }
    }

    // MARK: - Loan Section

    @ViewBuilder
    private func loanSection(_ account: Account) -> some View {
        let emi = account.emiAmount > 0 ? account.emiAmount : FinancialEngine.calculateEMI(
            principal: account.initialOutstandingBalance,
            annualRate: account.roi,
            tenureMonths: account.tenureRemaining
        )
        let progress = FinancialEngine.loanProgress(
            initial: account.initialOutstandingBalance,
            current: account.outstandingBalance
        )
        let split = FinancialEngine.currentMonthSplit(
            outstanding: account.outstandingBalance,
            roi: account.roi, emi: emi
        )

        VStack(spacing: 14) {
            Divider().background(.white.opacity(0.1))

            // Loan Name + Outstanding
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.name)
                        .font(.system(size: 13, weight: .bold))
                    Text("EMI: \(CurrencyFormatter.format(emi, masked: vm.isMasked))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.cyan)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(CurrencyFormatter.format(account.outstandingBalance, masked: vm.isMasked))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.red)
                    Text("Outstanding")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }

            // Progress Ring + Stats
            HStack(spacing: 16) {
                // Ring
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.08), lineWidth: 8)
                        .frame(width: 70, height: 70)
                    Circle()
                        .trim(from: 0, to: animateProgress ? CGFloat(min(progress.repaidPercent / 100, 1.0)) : 0)
                        .stroke(
                            LinearGradient(colors: [.mint, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 70, height: 70)
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(Int(progress.repaidPercent))%")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundColor(.mint)
                        Text("Repaid")
                            .font(.system(size: 7, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                }

                // Stats
                VStack(alignment: .leading, spacing: 6) {
                    statRow(label: "Repaid", value: CurrencyFormatter.format(progress.repaidAmount, masked: vm.isMasked), color: .mint)
                    statRow(label: "Remaining", value: CurrencyFormatter.format(account.outstandingBalance, masked: vm.isMasked), color: .red)
                    // Dynamic tenure: calculated from current outstanding, ROI, and fixed EMI
                    // Reflects rate drops and prepayments automatically
                    let dynamicTenure = FinancialEngine.remainingTenureMonths(
                        outstanding: account.outstandingBalance,
                        annualRate: account.roi,
                        emi: emi
                    )
                    let elapsed = monthsElapsed(account)
                    statRow(label: "Tenure", value: "\(dynamicTenure) mo left (of \(account.tenureRemaining))", color: .orange)
                    if let payoffDate = FinancialEngine.estimatedPayoffDate(
                        outstanding: account.outstandingBalance,
                        annualRate: account.roi, emi: emi
                    ) {
                        let formatter = DateFormatter()
                        let _ = formatter.dateFormat = "MMM yyyy"
                        statRow(label: "Payoff", value: formatter.string(from: payoffDate), color: .cyan)
                    }
                }

                Spacer()
            }

            // Principal vs Interest Split
            if emi > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    Text("THIS MONTH'S EMI SPLIT")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.secondary)

                    GeometryReader { geo in
                        let total = split.principal + split.interest
                        let principalWidth = total > 0 ? (split.principal / total) * geo.size.width : 0

                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(LinearGradient(colors: [.mint, .green], startPoint: .leading, endPoint: .trailing))
                                .frame(width: animateProgress ? principalWidth : 0)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(LinearGradient(colors: [.red, .pink], startPoint: .leading, endPoint: .trailing))
                        }
                    }
                    .frame(height: 10)

                    HStack {
                        HStack(spacing: 4) {
                            Circle().fill(.mint).frame(width: 5, height: 5)
                            Text("Principal: \(CurrencyFormatter.format(split.principal, masked: vm.isMasked))")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Circle().fill(.red).frame(width: 5, height: 5)
                            Text("Interest: \(CurrencyFormatter.format(split.interest, masked: vm.isMasked))")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            // Rate Change Timeline
            rateTimeline(account: account)

            // Quick Actions
            HStack(spacing: 10) {
                actionButton(icon: "tablecells", label: "Schedule") {
                    showAmortization = account
                }
                actionButton(icon: "chart.line.downtrend.xyaxis", label: "Prepay") {
                    showPrepaySimulator = account
                }
                // Show backfill only if loan start is in the past and has EMI set up
                if account.loanStartDate != nil && account.emiAmount > 0 {
                    actionButton(icon: "arrow.counterclockwise", label: "Backfill") {
                        showBackfill = account
                    }
                }
            }

            // Milestones
            milestonesView(progress: progress.repaidPercent)
        }
    }

    // MARK: - Actual vs Scheduled

    @ViewBuilder
    private func actualVsScheduled(account: Account, scheduledEMI: Double) -> some View {
        let cal = Calendar.current
        let now = Date()
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: now))!
        let monthEnd = cal.date(byAdding: .month, value: 1, to: monthStart)!

        let actualPaid = vm.transactions.filter { tx in
            tx.type == .transfer &&
            tx.toAccount == account.name &&
            tx.date >= monthStart && tx.date < monthEnd
        }.reduce(0.0) { $0 + $1.amount }

        if scheduledEMI > 0 {
            VStack(alignment: .leading, spacing: 4) {
                Text("ACTUAL VS SCHEDULED")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.secondary)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scheduled")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                        Text(CurrencyFormatter.format(scheduledEMI, masked: vm.isMasked))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Actual")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                        Text(CurrencyFormatter.format(actualPaid, masked: vm.isMasked))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(actualPaid >= scheduledEMI ? .mint : .orange)
                    }
                }
                .padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    // MARK: - Rate Change Timeline

    @ViewBuilder
    private func rateTimeline(account: Account) -> some View {
        let changes = vm.rateChanges(for: account.name)

        VStack(alignment: .leading, spacing: 6) {
            Text("RATE HISTORY")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.secondary)

            if changes.isEmpty {
                HStack {
                    Text("Current: \(String(format: "%.2f", account.roi))%")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.cyan)
                    Spacer()
                    Text("No rate changes recorded")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                            HStack(spacing: 3) {
                                VStack(spacing: 1) {
                                    Text("\(String(format: "%.2f", change.newRate))%")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(index == changes.count - 1 ? .cyan : .white.opacity(0.6))
                                    Text(shortDate(change.effectiveDate))
                                        .font(.system(size: 8))
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    index == changes.count - 1
                                    ? Color.cyan.opacity(0.15)
                                    : Color.white.opacity(0.05),
                                    in: RoundedRectangle(cornerRadius: 8)
                                )

                                if index < changes.count - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 7))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Milestones

    @ViewBuilder
    private func milestonesView(progress: Double) -> some View {
        let milestones: [(threshold: Double, emoji: String, label: String)] = [
            (25, "🥉", "25%"),
            (50, "🥈", "50%"),
            (75, "🥇", "75%"),
            (100, "🏆", "100%")
        ]

        HStack(spacing: 8) {
            ForEach(milestones, id: \.threshold) { milestone in
                HStack(spacing: 3) {
                    Text(milestone.emoji)
                        .font(.system(size: 12))
                    Text(milestone.label)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(progress >= milestone.threshold ? .mint : .secondary.opacity(0.4))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(
                    progress >= milestone.threshold
                    ? Color.mint.opacity(0.12)
                    : Color.white.opacity(0.03),
                    in: Capsule()
                )
                .opacity(progress >= milestone.threshold ? 1 : 0.5)
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func statRow(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.primary)
        }
    }

    @ViewBuilder
    private func actionButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundColor(.cyan)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.cyan.opacity(0.12), in: Capsule())
        }
    }

    private func monthsElapsed(_ account: Account) -> Int {
        let cal = Calendar.current
        let startDate = account.loanStartDate ?? account.createdAt
        let comps = cal.dateComponents([.month], from: startDate, to: Date())
        return max(0, comps.month ?? 0)
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM yy"
        return f.string(from: date)
    }
}

// MARK: - Add Rate Change Sheet

struct AddRateChangeSheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Environment(\.dismiss) private var dismiss
    @State private var newRate = ""
    @State private var effectiveDate = Date()

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 14) {
                            HStack {
                                Text("Current Rate:")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(String(format: "%.2f", account.roi))%")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.cyan)
                            }

                            TextField("New Rate (%)", text: $newRate)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                            DatePicker("Effective Date", selection: $effectiveDate, displayedComponents: .date)
                                .font(.system(size: 13))
                                .tint(.cyan)
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        guard let rate = Double(newRate), rate > 0 else { return }
                        let change = LoanRateChange(
                            loanAccountName: account.name,
                            effectiveDate: effectiveDate,
                            newRate: rate
                        )
                        vm.addRateChange(change)
                        dismiss()
                    } label: {
                        Text("Add Rate Change")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)

                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationTitle("New Rate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }
}

// MARK: - Backfill EMI Sheet

struct BackfillEMISheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let account: Account
    @Binding var sourceAccount: String
    let onConfirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var bankAccounts: [Account] {
        vm.accounts.filter { $0.type == .bank || $0.type == .wallet }
    }

    private var monthsToBackfill: Int {
        guard let startDate = account.loanStartDate else { return 0 }
        let cal = Calendar.current
        let comps = cal.dateComponents([.month], from: startDate, to: Date())
        return max(0, (comps.month ?? 0))
    }

    private var totalAmount: Double {
        Double(monthsToBackfill) * account.emiAmount
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                VStack(spacing: 16) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 14) {
                            // Info
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(account.name)
                                        .font(.system(size: 15, weight: .bold))
                                    Text("EMI: \(CurrencyFormatter.format(account.emiAmount, masked: false))")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.cyan)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(monthsToBackfill) months")
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                        .foregroundColor(.mint)
                                    Text("to generate")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                            }

                            Divider().background(.white.opacity(0.1))

                            HStack {
                                Text("Total:")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(CurrencyFormatter.format(totalAmount, masked: false))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.orange)
                            }

                            // Source account picker
                            VStack(alignment: .leading, spacing: 4) {
                                Text("DEBIT FROM ACCOUNT")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(bankAccounts, id: \.name) { acc in
                                        Button { sourceAccount = acc.name } label: {
                                            HStack {
                                                Text(acc.name)
                                                if sourceAccount == acc.name { Image(systemName: "checkmark") }
                                            }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(sourceAccount.isEmpty ? "Select Account" : sourceAccount)
                                            .foregroundColor(sourceAccount.isEmpty ? .secondary : .primary)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                }
                            }

                            Text("This will create \(monthsToBackfill) transfer transactions dated on the \(account.emiDueDate ?? 5)th of each month, from \(sourceAccount.isEmpty ? "selected account" : sourceAccount) → \(account.name)")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        guard !sourceAccount.isEmpty else { return }
                        onConfirm()
                    } label: {
                        Text("Generate \(monthsToBackfill) EMI Entries")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                sourceAccount.isEmpty ? Color.gray : Color(white: 0.25),
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                    }
                    .disabled(sourceAccount.isEmpty)
                    .padding(.horizontal)

                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationTitle("Backfill Past EMIs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
    }
}
