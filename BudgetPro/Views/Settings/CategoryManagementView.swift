import SwiftUI
import SwiftData

struct CategoryManagementView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var isExpanded = false
    @State private var showingAddCategory = false
    @State private var editingCategory: Category?
    @State private var showingDeleteAlert = false
    @State private var categoryToDelete: Category?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CATEGORIES")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
                .padding(.horizontal)

            GlassCard(cornerRadius: 16, padding: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    DisclosureGroup(isExpanded: $isExpanded) {
                        VStack(spacing: 20) {
                            Divider().background(.white.opacity(0.1))

                            // Add Button
                            Button { showingAddCategory = true } label: {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add New Category")
                                }
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.cyan)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(.cyan.opacity(0.1), in: Capsule())
                            }

                            // Expense Categories
                            categoryGroup(title: "EXPENSE", type: .expense)

                            // Income Categories
                            categoryGroup(title: "INCOME", type: .income)
                        }
                        .padding(.top, 16)
                    } label: {
                        HStack {
                            Image(systemName: "square.grid.2x2")
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(.indigo, in: RoundedRectangle(cornerRadius: 8))
                            Text("Manage Categories")
                                .font(.system(size: 16))
                                .foregroundColor(.primary)
                            Spacer()
                        }
                    }
                    .accentColor(.cyan)
                }
            }
            .padding(.horizontal)
        }
        .sheet(isPresented: $showingAddCategory) {
            CategorySheet(category: nil).environmentObject(vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingCategory) { cat in
            CategorySheet(category: cat).environmentObject(vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Category?", isPresented: $showingDeleteAlert, presenting: categoryToDelete) { cat in
            Button("Delete", role: .destructive) {
                vm.deleteCategory(cat)
                categoryToDelete = nil
            }
            Button("Cancel", role: .cancel) { categoryToDelete = nil }
        } message: { cat in
            Text("Are you sure you want to delete '\(cat.name)'? Transactions will lose their category association.")
        }
    }

    @ViewBuilder
    private func categoryGroup(title: String, type: CategoryType) -> some View {
        let cats = vm.categories.filter { $0.type == type && !Category.systemCategories.contains($0.name) }
        if !cats.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.caption).bold().foregroundColor(.secondary)
                ForEach(cats) { cat in
                    HStack {
                        Text(Category.icon(for: cat.name, storedEmoji: cat.emoji))
                        Text(cat.name)
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        if type == .expense && cat.budget > 0 {
                            Text(CurrencyFormatter.formatShort(cat.budget))
                                .font(.caption).bold()
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.mint.opacity(0.2), in: Capsule())
                                .foregroundColor(.mint)
                        }
                        
                        Button { editingCategory = cat } label: {
                            Image(systemName: "pencil").font(.system(size: 12)).foregroundColor(.cyan)
                        }
                        .padding(.leading, 8)

                        Button {
                            categoryToDelete = cat
                            showingDeleteAlert = true
                        } label: {
                            Image(systemName: "trash").font(.system(size: 12)).foregroundColor(.red)
                        }
                        .padding(.leading, 8)
                    }
                    .padding(.vertical, 4)
                    Divider().background(.white.opacity(0.1))
                }
            }
        }
    }
}

struct CategorySheet: View {
    @EnvironmentObject private var vm: AppViewModel
    let category: Category?
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var type: CategoryType = .expense
    @State private var budget = ""
    @State private var selectedEmoji: String = "📁"
    @State private var showEmojiPicker = false

    private static let emojiOptions: [String] = [
        "🛒", "🍽️", "🚗", "🏠", "💰", "💸", "🎁", "🔧",
        "📋", "📈", "📺", "🏛️", "📄", "📚", "🏥", "👕",
        "💅", "🧸", "📱", "📦", "🛡️", "🛍️", "🍿", "🐾",
        "✈️", "🏋️", "💡", "🌐", "⛽️", "☕️", "🍫", "💊",
        "🦷", "👟", "💍", "🎮", "🎵", "🎬", "📰", "✏️",
        "🏢", "📮", "💳", "🎓", "🏫", "👶", "🐄", "🥛",
        "🍞", "🧀", "🥚", "🍎", "🥦", "🍕", "🍔", "🌮",
        "🍣", "🍰", "🧁", "🍩", "🍪", "🥤", "🍷", "🍺",
        "🏡", "🏗️", "🎨", "🎯", "⚽️", "🎾", "🏀", "🎧",
        "💻", "⌚️", "📷", "🔑", "🧳", "🎪", "🎭", "🪴",
        "✨", "❤️", "⭐️", "🔥", "💎", "🌈", "☀️", "🌙"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                GradientBackground()
                ScrollView {
                VStack(spacing: 20) {
                    TypeToggle(selected: Binding(
                        get: { 
                            if type == .neutral { return .expense } 
                            return type == .income ? .income : .expense
                        },
                        set: { 
                            type = $0 == .income ? .income : .expense
                        }
                    ))
                    .padding(.horizontal)

                    GlassCard(cornerRadius: 20, padding: 20) {
                        VStack(alignment: .leading, spacing: 16) {
                            // Emoji Picker
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ICON").font(.caption).bold().foregroundColor(.secondary)
                                HStack(spacing: 12) {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            showEmojiPicker.toggle()
                                        }
                                    } label: {
                                        Text(selectedEmoji)
                                            .font(.system(size: 32))
                                            .frame(width: 52, height: 52)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Tap to change")
                                            .font(.system(size: 12))
                                            .foregroundColor(.secondary)
                                        if showEmojiPicker {
                                            Text("Pick an emoji below")
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(.cyan)
                                        }
                                    }
                                }

                                if showEmojiPicker {
                                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 8) {
                                        ForEach(Self.emojiOptions, id: \.self) { emoji in
                                            Button {
                                                selectedEmoji = emoji
                                                withAnimation(.easeInOut(duration: 0.2)) { showEmojiPicker = false }
                                            } label: {
                                                Text(emoji)
                                                    .font(.system(size: 22))
                                                    .frame(width: 36, height: 36)
                                                    .background(
                                                        selectedEmoji == emoji
                                                            ? Color.cyan.opacity(0.3)
                                                            : Color.clear,
                                                        in: RoundedRectangle(cornerRadius: 8)
                                                    )
                                            }
                                        }
                                    }
                                    .padding(.top, 4)
                                    .transition(.opacity)
                                }
                            }

                            Divider().background(.white.opacity(0.1))

                            VStack(alignment: .leading, spacing: 6) {
                                Text("NAME").font(.caption).bold().foregroundColor(.secondary)
                                TextField("Category Name", text: $name)
                                    .padding(10)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                                    .onChange(of: name) { _, newName in
                                        let suggested = Category.icon(for: newName)
                                        if suggested != "📁" {
                                            selectedEmoji = suggested
                                        }
                                    }
                            }

                            if type == .expense {
                                Divider().background(.white.opacity(0.1))
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("MONTHLY BUDGET (OPTIONAL)").font(.caption).bold().foregroundColor(.secondary)
                                    HStack {
                                        Text("₹").font(.system(size: 18, weight: .bold)).foregroundColor(.secondary)
                                        TextField("0", text: $budget)
                                            .font(.system(size: 18, weight: .bold, design: .rounded))
                                            .keyboardType(.decimalPad)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)

                    Button { save() } label: {
                        Text(category == nil ? "Add Category" : "Save Changes")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                }
                .padding(.top, 20)
                }
            }
            .navigationTitle(category == nil ? "New Category" : "Edit Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") { dismiss() }.foregroundColor(.cyan)
                }
            }
        }
        .onAppear {
            if let cat = category {
                name = cat.name
                type = cat.type
                budget = cat.budget > 0 ? String(format: "%.0f", cat.budget) : ""
                selectedEmoji = Category.icon(for: cat.name, storedEmoji: cat.emoji)
            }
        }
    }

    private func save() {
        guard !name.isEmpty else { return }
        let budgetVal = Double(budget) ?? 0

        if let existing = category {
            let oldName = existing.name
            existing.name = name
            existing.type = type
            existing.budget = budgetVal
            existing.emoji = selectedEmoji
            vm.updateCategory(oldName: oldName, category: existing)
        } else {
            let newCat = Category(name: name, type: type, budget: budgetVal, emoji: selectedEmoji)
            vm.addCategory(newCat)
        }
        dismiss()
    }
}
