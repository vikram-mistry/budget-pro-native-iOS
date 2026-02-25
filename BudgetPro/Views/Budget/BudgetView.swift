import SwiftUI
import Charts

struct BudgetView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var selectedCategory: String? = nil
    @State private var categoriesExpanded = true
    @State private var scrollOffset: CGFloat = 0
    @State private var showBudgetInfo = false

    private var spending: [(name: String, amount: Double, budget: Double)] {
        let categorySpending = vm.selectedCategorySpending
        let expenseCategories = vm.categories.filter { $0.type == .expense }
        return expenseCategories.compactMap { cat in
            let spent = categorySpending[cat.name] ?? 0
            guard spent > 0 || cat.budget > 0 else { return nil }
            return (cat.name, spent, cat.budget)
        }
        .sorted { $0.amount > $1.amount }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header (Only Title now)
            VStack(spacing: 16) {
                // Title
                HStack {
                    Text("Budget")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 16)
            .headerFade(scrollOffset: scrollOffset)

            ScrollView {
                VStack(spacing: 20) {
                    ScrollOffsetDetector()

                // Monthly Overview & Budget Progress Card
                GlassCard(cornerRadius: 20, padding: 16) {
                    VStack(spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text("Monthly Budget")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.secondary)
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            showBudgetInfo.toggle()
                                        }
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    } label: {
                                        Image(systemName: "info.circle.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(showBudgetInfo ? .mint : .secondary.opacity(0.5))
                                    }
                                }
                                Text(CurrencyFormatter.format(vm.settings.budgetMonthly, masked: vm.isMasked))
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Spent")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Text(CurrencyFormatter.format(vm.selectedMonthExpense, masked: vm.isMasked))
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                            }
                        }

                        if showBudgetInfo {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Budget Progress")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(vm.selectedBudgetUsedPercent))% used")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(vm.selectedBudgetUsedPercent > 100 ? .red : .secondary)
                                }

                                ProgressView(value: min(vm.selectedBudgetUsedPercent / 100, 1.0))
                                    .tint(
                                        vm.selectedBudgetUsedPercent > 100
                                        ? LinearGradient(colors: [.red, .pink], startPoint: .leading, endPoint: .trailing)
                                        : LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing)
                                    )

                                HStack {
                                    Text(CurrencyFormatter.format(vm.selectedBudgetRemaining, masked: vm.isMasked))
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(vm.selectedBudgetUsedPercent > 100 ? .red : .mint)
                                    Text("remaining")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(12)
                            .background(Color.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                            .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                    }
                }
                .padding(.horizontal)


                // Spending Breakdown (Pie Chart)
                VStack(alignment: .leading, spacing: 10) {
                    CategoryPieChart()
                        .frame(height: 250)
                        .padding(.horizontal)
                }

                // Spending This Cycle (Line Chart) - Full Width
                VStack(alignment: .leading, spacing: 10) {
                    SpendingLineChart()
                        .frame(height: 250)
                        .padding(.horizontal)
                }

                // Category Breakdown - Collapsible
                VStack(alignment: .leading, spacing: 0) {
                    DisclosureGroup(isExpanded: $categoriesExpanded) {
                        VStack(spacing: 12) {
                            ForEach(spending, id: \.name) { cat in
                                Button {
                                    vm.navigateToLogs(category: cat.name)
                                } label: {
                                    CategoryBar(name: cat.name, spent: cat.amount, budget: cat.budget, isMasked: vm.isMasked, emoji: vm.categories.first(where: { $0.name == cat.name })?.emoji)
                                }
                            }
                        }
                        .padding(.top, 12)
                    } label: {
                        Text("Expense Info (Category-wise) – \(vm.selectedMonthLabel)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                    }
                    .padding(.horizontal)
                    .accentColor(.cyan)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
    }
}
}

struct CategorySelection: Identifiable {
    let name: String
    var id: String { name }
}

struct CategoryBar: View {
    let name: String
    let spent: Double
    let budget: Double
    var isMasked: Bool = false
    var emoji: String? = nil

    var body: some View {
        SoftGlassCard(cornerRadius: 16, padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(Category.icon(for: name, storedEmoji: emoji))
                    Text(name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    Spacer()
                    Text(CurrencyFormatter.format(spent, masked: isMasked))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }

                if budget > 0 {
                    let progress = min(spent / budget, 1.0)
                    let isOver = spent > budget
                    let percentUsed = Int((spent / budget) * 100)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(.white.opacity(0.1))
                                .frame(height: 6)
                            Capsule()
                                .fill(isOver
                                    ? LinearGradient(colors: [.red, .pink], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: max(geo.size.width * progress, 6), height: 6)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Text("Budget: \(CurrencyFormatter.formatShort(budget))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(isOver ? "Over Budget!" : "\(percentUsed)% used")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(isOver ? .red : (percentUsed > 90 ? .orange : .mint))
                    }
                }
            }
        }
    }
}
