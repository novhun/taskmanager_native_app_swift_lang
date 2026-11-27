import SwiftUI
import SwiftData

struct ListEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc

    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue

    let existingList: TaskList?
    let theme: AppTheme
    let nextSortOrder: Int

    @State private var name: String = ""
    @State private var selectedHex: String = ListColorOption.presets[0].hex
    @State private var selectedSymbol: String = ListSymbolCatalog.symbols[0]

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    init(existingList: TaskList? = nil, theme: AppTheme, nextSortOrder: Int = 0) {
        self.existingList = existingList
        self.theme = theme
        self.nextSortOrder = nextSortOrder
        _name = State(initialValue: existingList?.name ?? "")
        _selectedHex = State(initialValue: existingList?.colorHex ?? ListColorOption.presets[0].hex)
        _selectedSymbol = State(initialValue: existingList?.iconName ?? ListSymbolCatalog.symbols[0])
    }

    private var selectedColor: Color {
        Color(hex: selectedHex)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackdropView(theme: theme)

                ScrollView {
                    VStack(spacing: 16) {
                        previewHeader
                        nameSection
                        colorSection
                        symbolSection
                    }
                    .padding()
                }
            }
            .navigationTitle(existingList == nil ? loc.t("new_list") : loc.t("edit_list"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(loc.t("cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingList == nil ? loc.t("create") : loc.t("save")) {
                        saveList()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 500)
        #endif
        .preferredColorScheme(theme.preferredColorScheme)
    }

    private var previewHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(selectedColor.gradient)
                    .frame(width: 64, height: 64)
                    .shadow(color: selectedColor.opacity(0.35), radius: 10, y: 4)

                Image(systemName: selectedSymbol)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
            }

            Text(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? loc.t("list_name_placeholder") : name)
                .font(AppFonts.detailTitle(density))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 18, tint: selectedColor.opacity(0.15))
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(loc.t("name"))
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(loc.t("list_name_example"), text: $name)
                .textFieldStyle(.plain)
                .font(AppFonts.body(density))
                .padding(12)
                .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 12)
        }
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t("color"))
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(ListColorOption.presets) { option in
                    Button {
                        selectedHex = option.hex
                    } label: {
                        ZStack {
                            Circle()
                                .fill(option.color.gradient)
                                .frame(width: 36, height: 36)

                            if selectedHex == option.hex {
                                Circle()
                                    .strokeBorder(.white, lineWidth: 2.5)
                                    .frame(width: 30, height: 30)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.name)
                }
            }
            .padding(12)
            .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 14)
        }
    }

    private var symbolSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t("icon"))
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(ListSymbolCatalog.symbols, id: \.self) { symbol in
                    Button {
                        selectedSymbol = symbol
                    } label: {
                        Image(systemName: symbol)
                            .font(.body.weight(.medium))
                            .foregroundStyle(selectedSymbol == symbol ? .white : .primary)
                            .frame(width: 40, height: 40)
                            .background(
                                selectedSymbol == symbol
                                    ? AnyShapeStyle(selectedColor.gradient)
                                    : AnyShapeStyle(Color.secondary.opacity(0.14)),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 14)
        }
    }

    private func saveList() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let existingList {
            existingList.name = trimmed
            existingList.colorHex = selectedHex
            existingList.iconName = selectedSymbol
        } else {
            let newList = TaskList(
                name: trimmed,
                iconName: selectedSymbol,
                colorHex: selectedHex,
                sortOrder: nextSortOrder
            )
            modelContext.insert(newList)
        }

        try? modelContext.save()
        dismiss()
    }
}
