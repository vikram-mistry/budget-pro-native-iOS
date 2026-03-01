import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var showArchive = false
    @State private var showAbout = false
    @State private var showingImportAlert = false
    @State private var showingResetAlert = false
    @State private var showingImportPicker = false
    @State private var showingImportSuccess = false
    @State private var showingImportError = false
    @State private var importErrorMessage: String?
    @State private var budgetText: String = ""
    @State private var showBudgetSaved = false
    @State private var budgetLoaded = false
    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header
            HStack {
                Text("Settings")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal)
            .padding(.bottom, 10)
            .headerFade(scrollOffset: scrollOffset)

            ScrollView {
                VStack(spacing: 20) {
                    ScrollOffsetDetector()

                // Budget & Cycle
                section("Preferences") {
                    settingRow(icon: "indianrupeesign.circle", color: .mint, title: "Monthly Budget") {
                        HStack(spacing: 0) {
                            if showBudgetSaved {
                                Text("✓ Saved")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.mint)
                                    .transition(.opacity.combined(with: .scale))
                                    .padding(.trailing, 6)
                            }
                            Text("₹")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.secondary)
                            TextField("0", text: $budgetText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .fixedSize(horizontal: true, vertical: false)
                                .onChange(of: budgetText) { _, newValue in
                                    guard budgetLoaded else { return }
                                    if let value = Double(newValue) {
                                        vm.settings.budgetMonthly = value
                                        vm.save()
                                        withAnimation(.easeInOut(duration: 0.3)) { showBudgetSaved = true }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                            withAnimation(.easeOut(duration: 0.4)) { showBudgetSaved = false }
                                        }
                                    }
                                }
                        }
                    }

                    settingRow(icon: "calendar", color: .cyan, title: "Month Start Date") {
                        Picker("", selection: $vm.settings.monthStartDate) {
                            ForEach(1...28, id: \.self) { day in
                                Text("\(day)\(FinancialEngine.ordinalSuffix(day))").tag(day)
                            }
                        }
                        .tint(.secondary)
                        .onChange(of: vm.settings.monthStartDate) { _, _ in
                            vm.save()
                            vm.recalcBalances()
                        }
                    }
                }
                
                CategoryManagementView()
                    .padding(.bottom, 10)

                // Loan ROI Management (only shown if loan accounts exist)
                RateChangeManagementCard()
                    .padding(.bottom, 10)

                // Security
                section("Security") {
                    Toggle(isOn: $vm.settings.faceIdEnabled) {
                        HStack(spacing: 12) {
                            Image(systemName: "faceid")
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(.blue, in: RoundedRectangle(cornerRadius: 8))
                            Text("Face ID Lock")
                        }
                    }
                    .onChange(of: vm.settings.faceIdEnabled) { _, _ in vm.save() }
                }

                // Data Management
                section("Data") {
                    Button { vm.exportJSON() } label: {
                        settingLabel(icon: "square.and.arrow.up", color: .orange, title: "Export Data (JSON)")
                    }

                    Button { showingImportPicker = true } label: {
                        settingLabel(icon: "square.and.arrow.down", color: .blue, title: "Import Data (JSON)")
                    }
                    .fileImporter(isPresented: $showingImportPicker, allowedContentTypes: [.json]) { result in
                        switch result {
                        case .success(let url):
                            if url.startAccessingSecurityScopedResource() {
                                defer { url.stopAccessingSecurityScopedResource() }
                                do {
                                    let data = try Data(contentsOf: url)
                                    // Make sure we have context
                                    if let context = vm.context {
                                         try DataManager.importJSON(data: data, context: context)
                                         vm.loadData()
                                         showingImportSuccess = true
                                    }
                                } catch {
                                    importErrorMessage = error.localizedDescription
                                    showingImportError = true
                                }
                            }
                        case .failure(let error):
                            importErrorMessage = error.localizedDescription
                            showingImportError = true
                        }
                    }
                    .alert("Import Successful", isPresented: $showingImportSuccess) {
                        Button("OK", role: .cancel) { }
                    }
                    .alert("Import Failed", isPresented: $showingImportError) {
                        Button("OK", role: .cancel) { }
                    } message: {
                        Text(importErrorMessage ?? "Unknown error")
                    }

                    Divider().background(.white.opacity(0.1))

                    Button { showingResetAlert = true } label: {
                        settingLabel(icon: "trash", color: .red, title: "Reset All Data")
                    }
                    .alert("Reset Everything?", isPresented: $showingResetAlert) {
                        Button("Delete All", role: .destructive) { vm.resetAllData() }
                        Button("Cancel", role: .cancel) { }
                    } message: {
                        Text("This cannot be undone.")
                    }
                }

                // Archive
                section("Archive") {
                    Button { showArchive = true } label: {
                        settingLabel(icon: "archivebox", color: .gray, title: "View Archived Data")
                    }
                }

                // About
                section("About") {
                    Button { showAbout = true } label: {
                        settingLabel(icon: "info.circle", color: .blue, title: "About Budget Pro")
                    }
                }
                }
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetPreferenceKey.self) { scrollOffset = $0 }
        .onAppear {
            budgetText = String(format: "%.0f", vm.settings.budgetMonthly)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                budgetLoaded = true
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .sheet(isPresented: $showArchive) {
            ArchiveView()
        }
        .fullScreenCover(isPresented: $showAbout) {
            AboutView()
        }
    }


    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: @escaping () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
                .padding(.horizontal)

            GlassCard(cornerRadius: 16, padding: 16) {
                VStack(spacing: 16) {
                    content()
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func settingRow<Content: View>(icon: String, color: Color, title: String, @ViewBuilder content: @escaping () -> Content) -> some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(color, in: RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.system(size: 16))
            }
            Spacer()
            content()
        }
    }

    @ViewBuilder
    private func settingLabel(icon: String, color: Color, title: String) -> some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(color, in: RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

}

struct ArchiveView: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var groupedTransactions: [String: [Transaction]] {
        Dictionary(grouping: vm.transactions) { tx in
            let date = tx.date
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM"
            return formatter.string(from: date)
        }
    }
    
    var sortedKeys: [String] {
        groupedTransactions.keys.sorted(by: >)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                
                if vm.transactions.isEmpty {
                     VStack {
                        Image(systemName: "archivebox")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("No transactions found")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(sortedKeys, id: \.self) { monthKey in
                            if let transactions = groupedTransactions[monthKey] {
                                let total = transactions.reduce(0) { $0 + ($1.type == .expense ? $1.amount : 0) }
                                
                                Section(header: Text(formatMonth(monthKey))) {
                                    HStack {
                                        Text("\(transactions.count) Transactions")
                                        Spacer()
                                        Text(CurrencyFormatter.formatShort(total))
                                    }
                                    Button("Export CSV") {
                                        exportCSV(transactions: transactions, filename: "Archive_\(monthKey).csv")
                                    }
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Archive")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func formatMonth(_ key: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"
        if let date = formatter.date(from: key) {
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: date)
        }
        return key
    }

    private func exportCSV(transactions: [Transaction], filename: String) {
        let csvString = CSVExporter.generateCSV(transactions: transactions)
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
            let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
            
            // Find Top Controller
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = windowScene.windows.first?.rootViewController {
                var topController = rootVC
                while let presented = topController.presentedViewController {
                    topController = presented
                }
                topController.present(activityVC, animated: true)
            }
        } catch {
            print("Error creating CSV: \(error)")
        }
    }
}

