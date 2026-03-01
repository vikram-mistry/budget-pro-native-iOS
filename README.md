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
| 📅 **Month-Wise Data Selection** | Browse historical data with a glass-styled month dropdown — all widgets update dynamically |
| 🏦 **Multi-Account Management** | Manage savings, checking, credit cards, loans, and cash accounts in one place |
| 💳 **Credit Card Tracking** | Track credit card expenses separately with due date reminders |
| 🏠 **Loan Analytics Dashboard** | Full loan tracking with progress ring, principal/interest split, dynamic tenure, rate timeline, amortization schedule, prepayment simulator, and CSV export |
| 🔄 **Recurring Rules** | Automate recurring transactions with flexible frequency options |
| 🔔 **Payment Alerts** | Get notified about upcoming bills and due dates |
| 📂 **Custom Categories** | Create custom expense categories with individual budgets |
| 📋 **Transaction Detail View** | Tap any transaction to see full details in a beautiful read-only modal |
| 🔒 **Face ID Security** | Protect your financial data with biometric authentication |
| 📤 **Export / Import** | Full data portability with CSV and JSON export/import |
| 📱 **Home Screen Widget** | Glanceable budget overview right on your home screen |
| 🎨 **Liquid Glass UI** | Premium iOS 26-inspired design with glassmorphism and smooth animations |
| ⚡ **Real-Time Sync** | Instant balance updates across all accounts and views |

---

## 🆕 What's New (Feb 2026)

- **Month-Wise Data Selection** — Navigate historical data with a dropdown on the Home screen. All analytics, pie charts, trend widgets, and the Budget screen update dynamically for the selected month.
- **Loan Account Type** — New account type with ROI, outstanding balance, EMI due date, and tenure remaining. Loan cards display outstanding balance with an info button for full details.
- **Transaction Detail Popup** — Tap any transaction in Logs to view full details in a glass-styled read-only modal.
- **Category Edit Bug Fix** — Editing predefined categories no longer creates duplicates. Changes propagate to all associated transactions.
- **Dynamic Update Propagation** — Renaming accounts or categories now automatically updates all related transaction records.
- **Net Worth Display** — Net worth amount now displays in white for improved readability.

---

## 🆕 What's New (Mar 2026)

### 🏠 Loan Analytics Dashboard
- **Progress Ring** — Visual repayment progress with percentage, repaid amount, remaining balance, and estimated payoff date.
- **Dynamic Tenure** — Tenure remaining auto-adjusts using the inverse EMI formula when ROI changes or prepayments are made (with fixed EMI).
- **Principal vs Interest Split** — Stacked bar showing how each EMI is divided between principal and interest.
- **Rate Change Timeline** — Visual timeline of all ROI changes for the loan.
- **Amortization Schedule** — Full month-by-month schedule with EMI, principal, interest, and outstanding columns. Supports floating rates via rate change history.
- **CSV Export** — Export the amortization schedule as a CSV file for offline analysis.
- **Prepayment Simulator** — Model lump-sum prepayments to see impact on tenure and interest saved.
- **Backfill Past EMIs** — Auto-generate transfer transactions for all months from loan start to today. Picks source bank account and creates entries dated on the EMI due date.

### 💰 Smart EMI Handling
- **Fixed EMI with Floating Rate** — EMI stays fixed at user-specified amount. When ROI changes, only the principal/interest split adjusts (matches SBI behavior).
- **EMI vs Prepayment Detection** — Transfers to loan accounts show a "Payment Type" picker (EMI Payment / Prepayment). EMI payments split into principal+interest; prepayments go 100% to principal.
- **SBI Daily Reducing Balance** — Interest calculated using `daysInMonth × outstanding × ROI / (daysInYear × 100)` formula.

### 🔧 Loan Account Setup
- **Loan Start Date** — Captured during account creation for accurate historical calculations.
- **Fixed EMI Amount** — User-specified EMI stored in account, used across all calculations.
- **Linked Bank Account** — Select source account when creating a loan; auto-creates a monthly recurring transfer rule for EMI.

### ⚙️ Rate Management
- **Manage Loan ROI** — Dedicated section in Settings (below Manage Categories) to add, edit, and delete rate changes with effective dates.
- **Inline Editing** — Edit rate and date directly within the rate change list.
- **Auto ROI Update** — Deleting the latest rate change reverts the account ROI to the previous rate.

### 🏷️ Other Improvements
- **Last 6-Month Info** — Renamed analytics chart for clarity.
- **Data Export/Import** — Loan fields (`loanStartDate`, `emiAmount`) included in JSON backup and restore.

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

### 🏠 Loan Analytics (Mar 2026)

<div align="center">
  <img src="Screenshots/LoanAnalytics.png" width="32%">
  <img src="Screenshots/ManageLoanROI.png" width="32%">
  <img src="Screenshots/AddLoanAccount.png" width="32%">
</div>

---

## 🏗 Architecture

```
BudgetPro/
├── App/                    # App entry point
├── Models/                 # SwiftData models (Transaction, Account, Category, LoanRateChange, etc.)
├── ViewModels/             # AppViewModel — central state management
├── Views/
│   ├── Home/               # Dashboard, loan analytics, amortization, prepayment simulator
│   ├── Logs/               # Transaction history with filters, detail popup, EMI/Prepay picker
│   ├── Budget/             # Budget overview and category breakdowns
│   ├── Add/                # Add new transaction entry (with loan payment type)
│   ├── Accounts/           # Account management (Loan setup with linked account)
│   ├── Due/                # Recurring rules and due payments
│   ├── Settings/           # Preferences, categories, Manage Loan ROI, about
│   └── Components/         # Reusable UI (GlassCard, GlassTabBar, etc.)
├── Services/               # FinancialEngine (EMI, amortization, daily reducing), DataManager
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

