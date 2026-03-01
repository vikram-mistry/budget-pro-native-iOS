import SwiftUI
import SwiftData

@main
struct BudgetProApp: App {
    @StateObject private var vm = AppViewModel()

    let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                Transaction.self,
                Account.self,
                Category.self,
                RecurringRule.self,
                AppSettings.self,
                LoanRateChange.self
            ])
            let config = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false
            )
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                GradientBackground()

                if vm.isLocked {
                    LockScreenView()
                        .environmentObject(vm)
                        .transition(.opacity)
                } else {
                    Group {
                        switch vm.selectedTab {
                        case .home: HomeView()
                        case .logs: LogsView()
                        case .budget: BudgetView()
                        case .add: AddEntryView()
                        case .accounts: AccountsView()
                        case .due: DueView()
                        case .settings: SettingsView()
                        }
                    }
                    .environmentObject(vm)
                    .transition(.opacity)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !vm.isLocked {
                    GlassTabBar(selectedTab: $vm.selectedTab)
                }
            }
            .onAppear {
                vm.setup(context: container.mainContext)
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
        }
        .modelContainer(container)
    }

    private func handleDeepLink(_ url: URL) {
        if url.host == "add" {
            vm.selectedTab = .add
        }
    }
}
