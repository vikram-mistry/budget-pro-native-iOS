import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()

                ScrollView {
                    VStack(spacing: 24) {

                        // App Identity
                        VStack(spacing: 14) {
                            Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
                                .font(.system(size: 72))
                                .foregroundStyle(
                                    LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .shadow(color: .cyan.opacity(0.4), radius: 20)

                            Text("Budget Pro")
                                .font(.system(size: 32, weight: .black, design: .rounded))

                            Text("v2.0 (Native)")
                                .font(.system(size: 14, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())

                            Text("Your personal finance companion")
                                .font(.system(size: 15))
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 20)

                        // Developer
                        glassSection {
                            sectionHeader("Developer")

                            aboutRow(icon: "person.fill", color: .blue, title: "Made by", value: "Vikram Mistry")

                            Divider().background(.white.opacity(0.1))

                            Button {
                                if let url = URL(string: "https://github.com/vikram-mistry") {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                HStack {
                                    HStack(spacing: 12) {
                                        Image(systemName: "link")
                                            .foregroundColor(.white)
                                            .frame(width: 30, height: 30)
                                            .background(.indigo, in: RoundedRectangle(cornerRadius: 8))
                                        Text("GitHub")
                                            .font(.system(size: 15))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Text("@vikram-mistry")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.cyan)
                                    Image(systemName: "arrow.up.right.square")
                                        .font(.system(size: 12))
                                        .foregroundColor(.cyan.opacity(0.7))
                                }
                            }
                        }

                        // Tech Stack
                        glassSection {
                            sectionHeader("Tech Stack")

                            aboutRow(icon: "swift", color: .orange, title: "Language", value: "Swift 5.9")
                            Divider().background(.white.opacity(0.1))
                            aboutRow(icon: "hammer.fill", color: .mint, title: "UI Framework", value: "SwiftUI")
                            Divider().background(.white.opacity(0.1))
                            aboutRow(icon: "cylinder.split.1x2.fill", color: .purple, title: "Database", value: "SwiftData")
                            Divider().background(.white.opacity(0.1))
                            aboutRow(icon: "cpu.fill", color: .cyan, title: "Architecture", value: "MVVM")
                            Divider().background(.white.opacity(0.1))
                            aboutRow(icon: "iphone", color: .blue, title: "Platform", value: "iOS 17+")
                            Divider().background(.white.opacity(0.1))
                            aboutRow(icon: "widget.small", color: .pink, title: "Extensions", value: "WidgetKit")
                        }

                        // Features
                        glassSection {
                            sectionHeader("Features")

                            featureItem(icon: "chart.pie.fill", color: .mint, text: "Smart Budget Tracking & Analytics")
                            featureItem(icon: "building.columns.fill", color: .blue, text: "Multi-Account Management")
                            featureItem(icon: "creditcard.fill", color: .purple, text: "Credit Card & Expense Tracking")
                            featureItem(icon: "repeat.circle.fill", color: .orange, text: "Recurring Rules & Auto Reminders")
                            featureItem(icon: "bell.badge.fill", color: .red, text: "Payment Alerts & Due Dates")
                            featureItem(icon: "square.grid.2x2.fill", color: .indigo, text: "Custom Categories with Budgets")
                            featureItem(icon: "lock.shield.fill", color: .cyan, text: "Face ID / Biometric Security")
                            featureItem(icon: "square.and.arrow.up.fill", color: .green, text: "CSV & JSON Export / Import")
                            featureItem(icon: "widget.small", color: .pink, text: "Home Screen Widget")
                            featureItem(icon: "paintbrush.fill", color: .yellow, text: "Liquid Glass UI Design")
                            featureItem(icon: "arrow.triangle.2.circlepath", color: .teal, text: "Real-Time Balance Sync")
                        }

                        // Source Code
                        glassSection {
                            sectionHeader("Open Source")

                            Button {
                                if let url = URL(string: "https://github.com/vikram-mistry/budget-pro-native-iOS") {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                HStack {
                                    HStack(spacing: 12) {
                                        Image(systemName: "chevron.left.forwardslash.chevron.right")
                                            .foregroundColor(.white)
                                            .frame(width: 30, height: 30)
                                            .background(.gray, in: RoundedRectangle(cornerRadius: 8))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Source Code on GitHub")
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundColor(.primary)
                                            Text("budget-pro-native-iOS")
                                                .font(.system(size: 12))
                                                .foregroundColor(.cyan)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.up.right.square")
                                        .font(.system(size: 14))
                                        .foregroundColor(.cyan.opacity(0.7))
                                }
                            }
                        }

                        // Footer
                        VStack(spacing: 8) {
                            Text("Crafted with ❤️ in India")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                            Text("© 2026 Vikram Mistry. All rights reserved.")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary.opacity(0.5))
                        }
                        .padding(.vertical, 20)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.cyan)
                }
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func glassSection<Content: View>(@ViewBuilder content: @escaping () -> Content) -> some View {
        GlassCard(cornerRadius: 20, padding: 16) {
            VStack(spacing: 14) {
                content()
            }
        }
    }

    @ViewBuilder
    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
            Spacer()
        }
    }

    @ViewBuilder
    private func aboutRow(icon: String, color: Color, title: String, value: String) -> some View {
        HStack {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(color, in: RoundedRectangle(cornerRadius: 8))
                Text(title)
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.primary)
        }
    }

    @ViewBuilder
    private func featureItem(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(color)
                .frame(width: 24)
            Text(text)
                .font(.system(size: 15))
                .foregroundColor(.primary.opacity(0.85))
            Spacer()
        }
    }
}
