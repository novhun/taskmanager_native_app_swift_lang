import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc

    let tasks: [TaskItem]
    let lists: [TaskList]
    @Binding var theme: AppTheme
    @Binding var textDensity: AppTextDensity

    @AppStorage("defaultPriorityRaw") private var defaultPriorityRaw: Int = TaskPriority.none.rawValue
    @AppStorage("defaultSortRaw") private var defaultSortRaw: String = TaskSortOption.smart.rawValue
    @AppStorage("showNotesPreview") private var showNotesPreview: Bool = true
    @AppStorage("confirmBeforeDelete") private var confirmBeforeDelete: Bool = true

    @State private var showingResetAlert: Bool = false
    @State private var statusMessage: String?
    @State private var exportURL: URL?

    let showsDoneButton: Bool

    init(
        tasks: [TaskItem],
        lists: [TaskList],
        theme: Binding<AppTheme>,
        textDensity: Binding<AppTextDensity>,
        showsDoneButton: Bool = true
    ) {
        self.tasks = tasks
        self.lists = lists
        self._theme = theme
        self._textDensity = textDensity
        self.showsDoneButton = showsDoneButton
    }

    private var activeCount: Int { tasks.filter { !$0.isCompleted }.count }
    private var completedCount: Int { tasks.filter { $0.isCompleted }.count }
    private var subtasksCount: Int { tasks.reduce(0) { $0 + $1.subtasks.count } }

    var body: some View {
        ZStack {
            ThemeBackdropView(theme: theme)

            ScrollView {
                VStack(spacing: 14) {
                    languageCard
                    appearanceAndTextCard
                    taskDefaultsCard
                    databaseStatsCard
                    aboutCard
                }
                .padding()
            }
        }
        .navigationTitle(loc.t("settings"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button(loc.t("done")) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            exportURL = TaskDatabaseService.exportBackupURL(tasks: tasks, lists: lists)
        }
        .onChange(of: tasks.count) { _, _ in
            exportURL = TaskDatabaseService.exportBackupURL(tasks: tasks, lists: lists)
        }
        .alert(loc.t("confirm_reset_title"), isPresented: $showingResetAlert) {
            Button(loc.t("cancel"), role: .cancel) {}
            Button(loc.t("erase_all"), role: .destructive) {
                TaskDatabaseService.eraseAllData(tasks: tasks, lists: lists, context: modelContext)
                exportURL = TaskDatabaseService.exportBackupURL(tasks: [], lists: [])
            }
        } message: {
            Text(loc.t("confirm_reset_message"))
        }
    }

    private var languageCard: some View {
        @Bindable var bindableLoc = loc

        return VStack(alignment: .leading, spacing: 12) {
            Label(loc.t("language_section"), systemImage: "globe")
                .font(AppFonts.caption(textDensity).weight(.semibold))
                .foregroundStyle(.secondary)

            AdaptiveGlassContainer(theme: theme, spacing: 8) {
                VStack(spacing: 8) {
                    ForEach(AppLanguage.allCases) { option in
                        let selected = loc.language == option
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                bindableLoc.language = option
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(selected ? Color.accentColor : .secondary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.nativeName)
                                        .font(AppFonts.taskTitle(textDensity))
                                        .foregroundStyle(.primary)
                                    Text(option.subtitle)
                                        .font(AppFonts.caption(textDensity))
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Text(option.rawValue.uppercased())
                                    .font(AppFonts.pill(textDensity).weight(.bold))
                                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        (selected ? Color.accentColor : Color.secondary).opacity(0.14),
                                        in: Capsule()
                                    )
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .themedCard(
                                theme: theme,
                                colorScheme: colorScheme,
                                cornerRadius: 12,
                                tint: selected ? Color.accentColor.opacity(0.24) : nil,
                                interactive: true
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var appearanceAndTextCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(loc.t("display_section"), systemImage: "paintbrush.fill")
                .font(AppFonts.caption(textDensity).weight(.semibold))
                .foregroundStyle(.secondary)

            AdaptiveGlassContainer(theme: theme, spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(AppTheme.allCases) { option in
                        let active = theme == option
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                theme = option
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: option.symbolName)
                                    .font(.subheadline.weight(.semibold))
                                Text(loc.t(option.titleKey))
                                    .font(AppFonts.pill(textDensity).weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(active ? Color.accentColor : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .themedCard(
                                theme: theme,
                                colorScheme: colorScheme,
                                cornerRadius: 12,
                                tint: active ? Color.accentColor.opacity(0.30) : nil,
                                interactive: true
                            )
                            .overlay {
                                if active {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Color.accentColor.opacity(0.8), lineWidth: 1.5)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(loc.t("text_size"), systemImage: "textformat.size")
                        .font(AppFonts.body(textDensity))
                    Spacer()
                    Text(loc.t(textDensity.titleKey))
                        .font(AppFonts.caption(textDensity))
                        .foregroundStyle(.secondary)
                }

                Picker(loc.t("text_size"), selection: $textDensity) {
                    ForEach(AppTextDensity.allCases) { density in
                        Text(loc.t(density.titleKey)).tag(density)
                    }
                }
                .pickerStyle(.segmented)
            }

            Divider()

            Toggle(isOn: $showNotesPreview) {
                Label(loc.t("show_notes_preview"), systemImage: "note.text")
                    .font(AppFonts.body(textDensity))
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var taskDefaultsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(loc.t("task_defaults_section"), systemImage: "checklist")
                .font(AppFonts.caption(textDensity).weight(.semibold))
                .foregroundStyle(.secondary)

            HStack {
                Label(loc.t("default_priority"), systemImage: "exclamationmark.circle")
                    .font(AppFonts.body(textDensity))
                Spacer()
                Picker(loc.t("default_priority"), selection: $defaultPriorityRaw) {
                    ForEach(TaskPriority.allCases) { level in
                        Text(level.title(loc)).tag(level.rawValue)
                    }
                }
                .labelsHidden()
            }

            Divider()

            HStack {
                Label(loc.t("default_sort"), systemImage: "arrow.up.arrow.down")
                    .font(AppFonts.body(textDensity))
                Spacer()
                Picker(loc.t("default_sort"), selection: $defaultSortRaw) {
                    ForEach(TaskSortOption.allCases) { option in
                        Text(option.title(loc)).tag(option.rawValue)
                    }
                }
                .labelsHidden()
            }

            Divider()

            Toggle(isOn: $confirmBeforeDelete) {
                Label(loc.t("confirm_delete"), systemImage: "trash.slash")
                    .font(AppFonts.body(textDensity))
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var databaseStatsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(loc.t("database_section"), systemImage: "internaldrive.fill")
                .font(AppFonts.caption(textDensity).weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                statPill(value: tasks.count, label: loc.t("total_tasks"), color: .blue)
                statPill(value: activeCount, label: loc.t("active_tasks"), color: .orange)
                statPill(value: completedCount, label: loc.t("completed_tasks"), color: .green)
            }

            HStack(spacing: 8) {
                statPill(value: lists.count, label: loc.t("custom_lists"), color: .indigo)
                statPill(value: subtasksCount, label: loc.t("subtasks_count"), color: .teal)
            }

            Divider()

            if let exportURL {
                ShareLink(item: exportURL) {
                    Label(loc.t("export_json"), systemImage: "square.and.arrow.up")
                        .font(AppFonts.body(textDensity).weight(.medium))
                        .frame(maxWidth: .infinity)
                }
                .themedActionButtonStyle(theme: theme, prominent: false)
            }

            HStack(spacing: 10) {
                Button {
                    TaskDatabaseService.insertSampleData(context: modelContext)
                    exportURL = TaskDatabaseService.exportBackupURL(tasks: tasks, lists: lists)
                    statusMessage = loc.t("samples_added")
                } label: {
                    Label(loc.t("restore_samples"), systemImage: "sparkles")
                        .font(AppFonts.caption(textDensity).weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
                .themedActionButtonStyle(theme: theme, prominent: false)

                if completedCount > 0 {
                    Button {
                        TaskDatabaseService.clearAllCompleted(tasks: tasks, context: modelContext)
                        exportURL = TaskDatabaseService.exportBackupURL(tasks: tasks, lists: lists)
                    } label: {
                        Label(loc.t("delete_completed_all"), systemImage: "checkmark.circle.badge.xmark")
                            .font(AppFonts.caption(textDensity).weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity)
                    }
                    .themedActionButtonStyle(theme: theme, prominent: false)
                }
            }

            if let statusMessage {
                Text(statusMessage)
                    .font(AppFonts.caption(textDensity))
                    .foregroundStyle(.green)
            }

            Button(role: .destructive) {
                showingResetAlert = true
            } label: {
                Label(loc.t("reset_database"), systemImage: "trash.fill")
                    .font(AppFonts.body(textDensity).weight(.medium))
                    .frame(maxWidth: .infinity)
            }
            .themedActionButtonStyle(theme: theme, prominent: false)
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var aboutCard: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [.indigo, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(loc.t("app_name"))
                    .font(AppFonts.sectionHeader(textDensity))
                Text(loc.t("local_storage_badge"))
                    .font(AppFonts.caption(textDensity))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(loc.t("version_label"))
                .font(AppFonts.pill(textDensity).weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.secondary.opacity(0.14), in: Capsule())
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private func statPill(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(AppFonts.smartTileCount(textDensity))
                .foregroundStyle(color)
                .monospacedDigit()
            Text(label)
                .font(AppFonts.pill(textDensity))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(theme.isGlass ? 0.18 : 0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
