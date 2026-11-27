import SwiftUI
import SwiftData

struct TaskDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc

    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue
    @AppStorage("confirmBeforeDelete") private var confirmBeforeDelete: Bool = true

    @Bindable var task: TaskItem
    let lists: [TaskList]
    let existingTags: [String]
    let theme: AppTheme
    let onDuplicate: (TaskItem) -> Void
    let onDelete: (TaskItem) -> Void

    @State private var newSubtaskTitle: String = ""
    @State private var newTagText: String = ""
    @State private var showingDeleteConfirm: Bool = false

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    private var hasDueDateBinding: Binding<Bool> {
        Binding(
            get: { task.dueDate != nil },
            set: { enabled in
                if enabled {
                    task.dueDate = task.dueDate ?? Date()
                } else {
                    task.dueDate = nil
                    task.hasTime = false
                }
                task.updatedAt = Date()
                try? modelContext.save()
            }
        )
    }

    private var dueDateBinding: Binding<Date> {
        Binding(
            get: { task.dueDate ?? Date() },
            set: { newDate in
                task.dueDate = newDate
                task.updatedAt = Date()
                try? modelContext.save()
            }
        )
    }

    private var selectedListIDBinding: Binding<UUID?> {
        Binding(
            get: { task.list?.id },
            set: { newID in
                task.list = lists.first { $0.id == newID }
                task.updatedAt = Date()
                try? modelContext.save()
            }
        )
    }

    var body: some View {
        ZStack {
            ThemeBackdropView(theme: theme)

            ScrollView {
                VStack(spacing: 14) {
                    headerCard
                    scheduleCard
                    organizationCard
                    subtasksCard
                    tagsCard
                    actionsFooter
                }
                .padding()
            }
        }
        .navigationTitle(loc.t("task_details"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .alert(loc.t("confirm_delete_title"), isPresented: $showingDeleteConfirm) {
            Button(loc.t("cancel"), role: .cancel) {}
            Button(loc.t("delete"), role: .destructive) {
                onDelete(task)
            }
        } message: {
            Text(loc.t("confirm_delete_message"))
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                        TaskDatabaseService.toggleCompletion(for: task, in: modelContext)
                    }
                } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(task.isCompleted ? .green : (task.priority == .none ? Color.accentColor : task.priority.color))
                        .symbolEffect(.bounce, value: task.isCompleted)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)

                TextField(loc.t("task_title_placeholder"), text: $task.title, axis: .vertical)
                    .font(AppFonts.detailTitle(density))
                    .strikethrough(task.isCompleted, color: .secondary)
                    .textFieldStyle(.plain)
                    .onChange(of: task.title) { _, _ in
                        task.updatedAt = Date()
                        try? modelContext.save()
                    }

                Button {
                    task.isFlagged.toggle()
                    task.updatedAt = Date()
                    try? modelContext.save()
                } label: {
                    Image(systemName: task.isFlagged ? "flag.fill" : "flag")
                        .font(.body)
                        .foregroundStyle(task.isFlagged ? .orange : .secondary)
                        .padding(6)
                        .background(
                            (task.isFlagged ? Color.orange.opacity(0.15) : Color.secondary.opacity(0.10)),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(task.isFlagged ? loc.t("remove_flag") : loc.t("flag_task"))
            }

            Divider()

            TextField(loc.t("notes_placeholder"), text: $task.notes, axis: .vertical)
                .font(AppFonts.body(density))
                .lineLimit(3...8)
                .textFieldStyle(.plain)
                .onChange(of: task.notes) { _, _ in
                    task.updatedAt = Date()
                    try? modelContext.save()
                }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("schedule"), systemImage: "calendar")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            Toggle(isOn: hasDueDateBinding.animation()) {
                Label(loc.t("due_date"), systemImage: "calendar.badge.clock")
                    .font(AppFonts.body(density))
            }

            if task.dueDate != nil {
                DatePicker(
                    loc.t("date"),
                    selection: dueDateBinding,
                    displayedComponents: task.hasTime ? [.date, .hourAndMinute] : [.date]
                )
                .font(AppFonts.body(density))

                Toggle(isOn: $task.hasTime.animation()) {
                    Label(loc.t("include_time"), systemImage: "clock")
                        .font(AppFonts.body(density))
                }
                .onChange(of: task.hasTime) { _, _ in
                    task.updatedAt = Date()
                    try? modelContext.save()
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    rescheduleChip(loc.t("smart_today"), option: .today)
                    rescheduleChip(loc.t("tomorrow"), option: .tomorrow)
                    rescheduleChip(loc.t("next_week"), option: .nextWeek)
                    if task.dueDate != nil {
                        rescheduleChip(loc.t("clear_date"), option: .clear)
                    }
                }
            }

            Divider()

            HStack {
                Label(loc.t("repeat"), systemImage: "repeat")
                    .font(AppFonts.body(density))
                Spacer()
                Picker(loc.t("repeat"), selection: Binding(
                    get: { task.recurrence },
                    set: {
                        task.recurrence = $0
                        try? modelContext.save()
                    }
                )) {
                    ForEach(TaskRecurrence.allCases) { option in
                        Text(option.title(loc)).tag(option)
                    }
                }
                .labelsHidden()
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private func rescheduleChip(_ title: String, option: RescheduleOption) -> some View {
        Button {
            withAnimation {
                TaskDatabaseService.reschedule(task, option: option, in: modelContext)
            }
        } label: {
            Text(title)
                .font(AppFonts.pill(density).weight(.semibold))
                .foregroundStyle(option == .clear ? Color.red : Color.accentColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    (option == .clear ? Color.red : Color.accentColor).opacity(0.12),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    private var organizationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("organization"), systemImage: "slider.horizontal.3")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            HStack {
                Label(loc.t("priority"), systemImage: task.priority.symbolName)
                    .font(AppFonts.body(density))
                    .foregroundStyle(task.priority == .none ? Color.primary : task.priority.color)
                Spacer()
                Picker(loc.t("priority"), selection: Binding(
                    get: { task.priority },
                    set: {
                        task.priority = $0
                        try? modelContext.save()
                    }
                )) {
                    ForEach(TaskPriority.allCases) { level in
                        Label(level.title(loc), systemImage: level.symbolName).tag(level)
                    }
                }
                .labelsHidden()
            }

            Divider()

            HStack {
                Label(loc.t("list"), systemImage: task.list?.iconName ?? "tray.fill")
                    .font(AppFonts.body(density))
                    .foregroundStyle(task.list?.color ?? .teal)
                Spacer()
                Picker(loc.t("list"), selection: selectedListIDBinding) {
                    Text(loc.t("smart_inbox")).tag(UUID?.none)
                    ForEach(lists) { list in
                        Label(loc.localizedListName(list.name), systemImage: list.iconName).tag(UUID?.some(list.id))
                    }
                }
                .labelsHidden()
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var subtasksCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(loc.t("checklist"), systemImage: "checklist")
                    .font(AppFonts.caption(density).weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                if !task.subtasks.isEmpty {
                    Text("\(task.completedSubtaskCount)/\(task.subtasks.count)")
                        .font(AppFonts.pill(density).weight(.semibold))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if !task.subtasks.isEmpty {
                ProgressView(
                    value: Double(task.completedSubtaskCount),
                    total: Double(max(task.subtasks.count, 1))
                )
                .tint(task.completedSubtaskCount == task.subtasks.count ? .green : .accentColor)

                ForEach(task.sortedSubtasks) { subtask in
                    SubtaskRow(subtask: subtask, placeholder: loc.t("subtask_placeholder"), density: density) {
                        modelContext.delete(subtask)
                        task.updatedAt = Date()
                        try? modelContext.save()
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "plus.circle")
                    .foregroundStyle(.secondary)

                TextField(loc.t("add_checklist_item"), text: $newSubtaskTitle)
                    .font(AppFonts.body(density))
                    .textFieldStyle(.plain)
                    .onSubmit(addSubtask)

                if !newSubtaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(loc.t("add"), action: addSubtask)
                        .font(AppFonts.pill(density).weight(.semibold))
                        .themedActionButtonStyle(theme: theme, prominent: true)
                }
            }
            .padding(.top, 2)
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var tagsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("tags"), systemImage: "tag.fill")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            if !task.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(task.tags, id: \.self) { tag in
                            HStack(spacing: 4) {
                                Image(systemName: "number")
                                    .font(.caption2)
                                Text(loc.localizedTagName(tag))
                                    .font(AppFonts.pill(density).weight(.medium))
                                Button {
                                    task.tags.removeAll { $0 == tag }
                                    task.updatedAt = Date()
                                    try? modelContext.save()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.indigo.opacity(theme.isGlass ? 0.30 : 0.18), in: Capsule())
                            .foregroundStyle(theme.isGlass ? Color(red: 0.68, green: 0.72, blue: 1.0) : .indigo)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "number.circle")
                    .foregroundStyle(.secondary)
                TextField(loc.t("add_tag"), text: $newTagText)
                    .font(AppFonts.body(density))
                    .textFieldStyle(.plain)
                    .onSubmit(addTag)

                if !newTagText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(loc.t("add"), action: addTag)
                        .font(AppFonts.pill(density).weight(.semibold))
                        .themedActionButtonStyle(theme: theme, prominent: false)
                }
            }

            let suggestions = existingTags.filter { !task.tags.contains($0) }
            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(suggestions, id: \.self) { suggestion in
                            Button {
                                task.tags.append(suggestion)
                                task.updatedAt = Date()
                                try? modelContext.save()
                            } label: {
                                Label(loc.localizedTagName(suggestion), systemImage: "plus")
                                    .font(AppFonts.pill(density))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.secondary.opacity(0.14), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var actionsFooter: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    let copy = TaskDatabaseService.duplicate(task, copyLabel: loc.t("copy_suffix"), in: modelContext)
                    onDuplicate(copy)
                } label: {
                    Label(loc.t("duplicate"), systemImage: "doc.on.doc")
                        .font(AppFonts.body(density).weight(.medium))
                        .frame(maxWidth: .infinity)
                }
                .themedActionButtonStyle(theme: theme, prominent: false)

                Button(role: .destructive) {
                    if confirmBeforeDelete {
                        showingDeleteConfirm = true
                    } else {
                        onDelete(task)
                    }
                } label: {
                    Label(loc.t("delete_task"), systemImage: "trash")
                        .font(AppFonts.body(density).weight(.medium))
                        .frame(maxWidth: .infinity)
                }
                .themedActionButtonStyle(theme: theme, prominent: false)
            }

            VStack(spacing: 3) {
                Text(loc.t("created_at", task.createdAt.formatted(date: .abbreviated, time: .shortened)))
                if let completedAt = task.completedAt {
                    Text(loc.t("completed_at", completedAt.formatted(date: .abbreviated, time: .shortened)))
                }
            }
            .font(AppFonts.pill(density))
            .foregroundStyle(.secondary)
            .padding(.top, 2)
        }
    }

    private func addSubtask() {
        let trimmed = newSubtaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (task.subtasks.map(\.sortOrder).max() ?? -1) + 1
        let item = SubTaskItem(title: trimmed, sortOrder: nextOrder, parentTask: task)
        modelContext.insert(item)
        task.updatedAt = Date()
        try? modelContext.save()
        newSubtaskTitle = ""
    }

    private func addTag() {
        let cleaned = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard !cleaned.isEmpty else { return }
        if !task.tags.contains(cleaned) {
            task.tags.append(cleaned)
            task.updatedAt = Date()
            try? modelContext.save()
        }
        newTagText = ""
    }
}

private struct SubtaskRow: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var subtask: SubTaskItem
    let placeholder: String
    let density: AppTextDensity
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    subtask.isCompleted.toggle()
                    subtask.parentTask?.updatedAt = Date()
                    try? modelContext.save()
                }
            } label: {
                Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(subtask.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            TextField(placeholder, text: $subtask.title)
                .font(AppFonts.body(density))
                .textFieldStyle(.plain)
                .strikethrough(subtask.isCompleted, color: .secondary)
                .foregroundStyle(subtask.isCompleted ? .secondary : .primary)
                .onChange(of: subtask.title) { _, _ in
                    subtask.parentTask?.updatedAt = Date()
                    try? modelContext.save()
                }

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}
