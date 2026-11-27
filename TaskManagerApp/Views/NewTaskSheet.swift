import SwiftUI
import SwiftData

struct NewTaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc

    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue
    @AppStorage("defaultPriorityRaw") private var defaultPriorityRaw: Int = TaskPriority.none.rawValue

    let lists: [TaskList]
    let existingTags: [String]
    let defaultList: TaskList?
    let defaultDueDate: Date?
    let defaultFlagged: Bool
    let defaultTag: String?
    let theme: AppTheme
    let onCreated: ((TaskItem) -> Void)?

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var hasDueDate: Bool = false
    @State private var dueDate: Date = Date()
    @State private var hasTime: Bool = false
    @State private var priority: TaskPriority = .none
    @State private var isFlagged: Bool = false
    @State private var recurrence: TaskRecurrence = .none
    @State private var selectedListID: UUID?
    @State private var subtaskDrafts: [String] = []
    @State private var newSubtaskText: String = ""
    @State private var tags: [String] = []
    @State private var newTagText: String = ""

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    init(
        lists: [TaskList],
        existingTags: [String],
        defaultList: TaskList? = nil,
        defaultDueDate: Date? = nil,
        defaultFlagged: Bool = false,
        defaultTag: String? = nil,
        theme: AppTheme,
        onCreated: ((TaskItem) -> Void)? = nil
    ) {
        self.lists = lists
        self.existingTags = existingTags
        self.defaultList = defaultList
        self.defaultDueDate = defaultDueDate
        self.defaultFlagged = defaultFlagged
        self.defaultTag = defaultTag
        self.theme = theme
        self.onCreated = onCreated

        _hasDueDate = State(initialValue: defaultDueDate != nil)
        _dueDate = State(initialValue: defaultDueDate ?? Date())
        _isFlagged = State(initialValue: defaultFlagged)
        _selectedListID = State(initialValue: defaultList?.id)
        _tags = State(initialValue: defaultTag.map { [$0] } ?? [])
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackdropView(theme: theme)

                ScrollView {
                    VStack(spacing: 14) {
                        titleAndNotesCard
                        scheduleCard
                        organizationCard
                        subtasksCard
                        tagsCard
                    }
                    .padding()
                }
            }
            .navigationTitle(loc.t("new_task"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .onAppear {
                priority = TaskPriority(rawValue: defaultPriorityRaw) ?? .none
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(loc.t("cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(loc.t("add_task")) {
                        createTask()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 580)
        #endif
        .preferredColorScheme(theme.preferredColorScheme)
    }

    private var titleAndNotesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField(loc.t("task_title_placeholder"), text: $title)
                .font(AppFonts.detailTitle(density))
                .textFieldStyle(.plain)

            Divider()

            TextField(loc.t("notes_placeholder"), text: $notes, axis: .vertical)
                .font(AppFonts.body(density))
                .lineLimit(3...6)
                .textFieldStyle(.plain)
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("schedule"), systemImage: "calendar")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            Toggle(isOn: $hasDueDate.animation()) {
                Label(loc.t("due_date"), systemImage: "calendar.badge.clock")
                    .font(AppFonts.body(density))
            }

            if hasDueDate {
                DatePicker(
                    loc.t("date"),
                    selection: $dueDate,
                    displayedComponents: hasTime ? [.date, .hourAndMinute] : [.date]
                )
                .font(AppFonts.body(density))

                Toggle(isOn: $hasTime.animation()) {
                    Label(loc.t("include_time"), systemImage: "clock")
                        .font(AppFonts.body(density))
                }
            }

            Divider()

            HStack {
                Label(loc.t("repeat"), systemImage: "repeat")
                    .font(AppFonts.body(density))
                Spacer()
                Picker(loc.t("repeat"), selection: $recurrence) {
                    ForEach(TaskRecurrence.allCases) { item in
                        Text(item.title(loc)).tag(item)
                    }
                }
                .labelsHidden()
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var organizationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("details"), systemImage: "slider.horizontal.3")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            HStack {
                Label(loc.t("priority"), systemImage: priority.symbolName)
                    .font(AppFonts.body(density))
                    .foregroundStyle(priority == .none ? Color.primary : priority.color)
                Spacer()
                Picker(loc.t("priority"), selection: $priority) {
                    ForEach(TaskPriority.allCases) { item in
                        Label(item.title(loc), systemImage: item.symbolName).tag(item)
                    }
                }
                .labelsHidden()
            }

            Divider()

            Toggle(isOn: $isFlagged) {
                Label(loc.t("flagged"), systemImage: "flag.fill")
                    .font(AppFonts.body(density))
                    .foregroundStyle(isFlagged ? .orange : .primary)
            }

            Divider()

            HStack {
                Label(loc.t("list"), systemImage: "folder.fill")
                    .font(AppFonts.body(density))
                Spacer()
                Picker(loc.t("list"), selection: $selectedListID) {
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
            Label(loc.t("checklist"), systemImage: "checklist")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(Array(subtaskDrafts.enumerated()), id: \.offset) { index, item in
                HStack {
                    Image(systemName: "circle")
                        .foregroundStyle(.secondary)
                    Text(item)
                        .font(AppFonts.body(density))
                    Spacer()
                    Button {
                        subtaskDrafts.remove(at: index)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 2)
            }

            HStack {
                TextField(loc.t("add_subtask"), text: $newSubtaskText)
                    .font(AppFonts.body(density))
                    .textFieldStyle(.plain)
                    .onSubmit(addSubtaskDraft)

                Button(action: addSubtaskDraft) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .disabled(newSubtaskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(14)
        .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 16)
    }

    private var tagsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(loc.t("tags"), systemImage: "tag.fill")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)

            if !tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(tags, id: \.self) { tag in
                            HStack(spacing: 4) {
                                Image(systemName: "number")
                                    .font(.caption2)
                                Text(loc.localizedTagName(tag))
                                    .font(AppFonts.pill(density).weight(.medium))
                                Button {
                                    tags.removeAll { $0 == tag }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.indigo.opacity(0.18), in: Capsule())
                            .foregroundStyle(.indigo)
                        }
                    }
                }
            }

            HStack {
                TextField(loc.t("add_tag"), text: $newTagText)
                    .font(AppFonts.body(density))
                    .textFieldStyle(.plain)
                    .onSubmit(addTag)

                Button(action: addTag) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .disabled(newTagText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            let suggestions = existingTags.filter { !tags.contains($0) }
            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(suggestions, id: \.self) { suggestion in
                            Button {
                                tags.append(suggestion)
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

    private func addSubtaskDraft() {
        let trimmed = newSubtaskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        subtaskDrafts.append(trimmed)
        newSubtaskText = ""
    }

    private func addTag() {
        let cleaned = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard !cleaned.isEmpty, !tags.contains(cleaned) else {
            newTagText = ""
            return
        }
        tags.append(cleaned)
        newTagText = ""
    }

    private func createTask() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        let targetList = lists.first { $0.id == selectedListID }
        let task = TaskItem(
            title: trimmedTitle,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            dueDate: hasDueDate ? dueDate : nil,
            hasTime: hasDueDate ? hasTime : false,
            priority: priority,
            isFlagged: isFlagged,
            recurrence: recurrence,
            tags: tags,
            list: targetList
        )
        modelContext.insert(task)

        for (index, subTitle) in subtaskDrafts.enumerated() {
            let sub = SubTaskItem(title: subTitle, sortOrder: index, parentTask: task)
            modelContext.insert(sub)
        }

        try? modelContext.save()
        onCreated?(task)
        dismiss()
    }
}
