# Budget Pro — Native iOS

<p align="center">
  <img src="https://img.shields.io/badge/Swift-5.9-orange?logo=swift" />
  <img src="https://img.shields.io/badge/SwiftUI-Framework-blue?logo=swift" />
  <img src="https://img.shields.io/badge/iOS-17%2B-lightgrey?logo=apple" />
  <img src="https://img.shields.io/badge/Architecture-MVVM-purple" />
  <img src="https://img.shields.io/badge/Database-SwiftData-green" />
</p>

A beautifully crafted, native iOS personal finance app built entirely with **SwiftUI** and **SwiftData**. Track your spending, manage budgets, and stay on top of your finances — all with a stunning Liquid Glass UI.

---

## ✨ Features

| Feature | Description |
|---|---|
| 📊 **Smart Budget Tracking** | Set monthly budgets and track spending with real-time analytics and visual breakdowns |
| 🏦 **Multi-Account Management** | Manage savings, checking, credit cards, and cash accounts in one place |
| 💳 **Credit Card Tracking** | Track credit card expenses separately with due date reminders |
| 🔄 **Recurring Rules** | Automate recurring transactions with flexible frequency options |
| 🔔 **Payment Alerts** | Get notified about upcoming bills and due dates |
| 📂 **Custom Categories** | Create custom expense categories with individual budgets |
| 🔒 **Face ID Security** | Protect your financial data with biometric authentication |
| 📤 **Export / Import** | Full data portability with CSV and JSON export/import |
| 📱 **Home Screen Widget** | Glanceable budget overview right on your home screen |
| 🎨 **Liquid Glass UI** | Premium iOS 26-inspired design with glassmorphism and smooth animations |
| ⚡ **Real-Time Sync** | Instant balance updates across all accounts and views |

---

## 🛠 Tech Stack

| Technology | Purpose |
|---|---|
| **Swift 5.9** | Programming language |
| **SwiftUI** | Declarative UI framework |
| **SwiftData** | Persistent data storage |
| **WidgetKit** | Home screen widget |
| **MVVM** | Architecture pattern |
| **iOS 17+** | Minimum deployment target |

---

## 📱 Screenshots

<div align="center">
  <img src="Screenshots/Home.png" width="32%">
  <img src="Screenshots/Logs.png" width="32%">
  <img src="Screenshots/Budget.png" width="32%">
  <img src="Screenshots/Accounts.png" width="32%">
  <img src="Screenshots/Settings.png" width="32%">
</div>
---

## 🏗 Architecture

```
BudgetPro/
├── App/                    # App entry point
├── Models/                 # SwiftData models (Transaction, Account, Category, etc.)
├── ViewModels/             # AppViewModel — central state management
├── Views/
│   ├── Home/               # Dashboard, pie charts, recent transactions
│   ├── Logs/               # Transaction history with filters
│   ├── Budget/             # Budget overview and category breakdowns
│   ├── Add/                # Add new transaction entry
│   ├── Accounts/           # Account management
│   ├── Due/                # Recurring rules and due payments
│   ├── Settings/           # Preferences, categories, about
│   └── Components/         # Reusable UI (GlassCard, GlassTabBar, etc.)
├── Services/               # FinancialEngine, DataManager, WidgetDataBridge
└── Utils/                  # Formatters, extensions, helpers
```

---

## 🚀 Getting Started

### Prerequisites
- Xcode 15+
- iOS 17+ device or simulator
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (for project generation)

### Setup
```bash
# Clone the repository
git clone https://github.com/vikram-mistry/budget-pro-native-iOS.git
cd budget-pro-native-iOS

# Generate the Xcode project
xcodegen generate

# Open in Xcode
open BudgetPro.xcodeproj
```

### Build & Run
1. Select your target device or simulator
2. Press `Cmd + R` to build and run

---

## 👨‍💻 Developer

**Vikram Mistry**

- GitHub: [@vikram-mistry](https://github.com/vikram-mistry)

---

## 📄 License

This project is for personal use. All rights reserved.

---

<p align="center">
  Crafted with ❤️ in India
</p>
