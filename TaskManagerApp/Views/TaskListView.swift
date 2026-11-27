import SwiftUI
import SwiftData

struct TaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(LocalizationManager.self) private var loc

    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue
    @AppStorage("defaultPriorityRaw") private var defaultPriorityRaw: Int = TaskPriority.none.rawValue
    @AppStorage("defaultSortRaw") private var defaultSortRaw: String = TaskSortOption.smart.rawValue
    @AppStorage("confirmBeforeDelete") private var confirmBeforeDelete: Bool = true

    let selection: SidebarSelection
    let allTasks: [TaskItem]
    let lists: [TaskList]
    @Binding var selectedTask: TaskItem?
    @Binding var theme: AppTheme

    let onOpenNewTask: () -> Void
    let onOpenTaskDetail: (TaskItem) -> Void
    let onOpenSettings: () -> Void

    @State private var searchText: String = ""
    @State private var sortOption: TaskSortOption = .smart
    @State private var hasAppliedDefaultSort: Bool = false
    @State private var filterOption: TaskFilterOption = .all
    @State private var quickAddTitle: String = ""
    @State private var pendingDeleteTask: TaskItem?
    @FocusState private var quickAddFocused: Bool

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    private var isCompactWidth: Bool {
        #if os(iOS)
        return horizontalSizeClass == .compact
        #else
        return false
        #endif
    }

    private var sectionMeta: (title: String, icon: String, color: Color) {
        switch selection {
        case .smart(let smart):
            return (smart.title(loc), smart.symbolName, smart.color)
        case .list(let listID):
            if let list = lists.first(where: { $0.id == listID }) {
                return (loc.localizedListName(list.name), list.iconName, list.color)
            }
            return (loc.t("list"), "list.bullet", .blue)
        case .tag(let tag):
            return ("#\(loc.localizedTagName(tag))", "number.circle.fill", .indigo)
        }
    }

    private var scopedTasks: [TaskItem] {
        allTasks.filter { task in
            switch selection {
            case .smart(let smart):
                switch smart {
                case .today:
                    return task.isDueToday || task.isOverdue
                case .upcoming:
                    return task.dueDate != nil && !task.isCompleted
                case .flagged:
                    return task.isFlagged
                case .all:
                    return true
                case .inbox:
                    return task.list == nil
                case .completed:
                    return task.isCompleted
                }
            case .list(let listID):
                return task.list?.id == listID
            case .tag(let tag):
                return task.tags.contains(tag)
            }
        }
    }

    private var visibleTasks: [TaskItem] {
        let filteredByStatus = scopedTasks.filter { task in
            if case .smart(.completed) = selection {
                return task.isCompleted
            }
            switch filterOption {
            case .all:
                return true
            case .active:
                return !task.isCompleted
            case .completed:
                return task.isCompleted
            case .highPriority:
                return !task.isCompleted && (task.priority == .high || task.priority == .urgent)
            }
        }

        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched = trimmedSearch.isEmpty ? filteredByStatus : filteredByStatus.filter { task in
            task.title.localizedCaseInsensitiveContains(trimmedSearch)
            || task.notes.localizedCaseInsensitiveContains(trimmedSearch)
            || task.tags.contains {
                $0.localizedCaseInsensitiveContains(trimmedSearch)
                || loc.localizedTagName($0).localizedCaseInsensitiveContains(trimmedSearch)
            }
            || (task.list.map {
                $0.name.localizedCaseInsensitiveContains(trimmedSearch)
                || loc.localizedListName($0.name).localizedCaseInsensitiveContains(trimmedSearch)
            } ?? false)
        }

        return searched.sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted {
                return !lhs.isCompleted
            }
            switch sortOption {
            case .smart:
                if lhs.isOverdue != rhs.isOverdue { return lhs.isOverdue }
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                switch (lhs.dueDate, rhs.dueDate) {
                case let (lDate?, rDate?):
                    if lDate != rDate { return lDate < rDate }
                case (_?, nil):
                    return true
                case (nil, _?):
                    return false
                case (nil, nil):
                    break
                }
                return lhs.createdAt > rhs.createdAt
            case .dueDate:
                switch (lhs.dueDate, rhs.dueDate) {
                case let (lDate?, rDate?):
                    return lDate < rDate
                case (_?, nil):
                    return true
                case (nil, _?):
                    return false
                case (nil, nil):
                    return lhs.createdAt > rhs.createdAt
                }
            case .priority:
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                return lhs.createdAt > rhs.createdAt
            case .title:
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            case .newest:
                return lhs.createdAt > rhs.createdAt
            }
        }
    }

    private var activeCount: Int {
        scopedTasks.filter { !$0.isCompleted }.count
    }

    private var completedCount: Int {
        scopedTasks.filter { $0.isCompleted }.count
    }

    private var overdueCount: Int {
        scopedTasks.filter { $0.isOverdue }.count
    }

    private var showListBadge: Bool {
        if case .list = selection { return false }
        return true
    }

    var body: some View {
        ZStack {
            ThemeBackdropView(theme: theme)

            VStack(spacing: 0) {
                if visibleTasks.isEmpty {
                    ScrollView {
                        VStack(spacing: 14) {
                            summaryHeader
                            filterBar
                            emptyState
                                .padding(.top, 20)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                    }
                    .scrollDismissesKeyboard(.interactively)
                } else {
                    List {
                        Section {
                            VStack(spacing: 10) {
                                summaryHeader
                                filterBar
                            }
                            .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }

                        Section {
                            ForEach(visibleTasks) { task in
                                TaskRowView(
                                    task: task,
                                    theme: theme,
                                    showListBadge: showListBadge,
                                    isSelected: !isCompactWidth && selectedTask?.id == task.id,
                                    onToggleComplete: {
                                        TaskDatabaseService.toggleCompletion(for: task, in: modelContext)
                                    },
                                    onSelect: {
                                        selectedTask = task
                                        onOpenTaskDetail(task)
                                    }
                                )
                                .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        TaskDatabaseService.toggleCompletion(for: task, in: modelContext)
                                    } label: {
                                        Label(
                                            task.isCompleted ? loc.t("reopen") : loc.t("complete"),
                                            systemImage: task.isCompleted ? "arrow.uturn.backward.circle" : "checkmark.circle.fill"
                                        )
                                    }
                                    .tint(.green)

                                    Button {
                                        task.isFlagged.toggle()
                                        task.updatedAt = Date()
                                        try? modelContext.save()
                                    } label: {
                                        Label(
                                            task.isFlagged ? loc.t("remove_flag") : loc.t("flag_task"),
                                            systemImage: task.isFlagged ? "flag.slash.fill" : "flag.fill"
                                        )
                                    }
                                    .tint(.orange)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        requestDelete(task)
                                    } label: {
                                        Label(loc.t("delete"), systemImage: "trash.fill")
                                    }
                                }
                                .contextMenu {
                                    taskContextMenu(for: task)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .safeAreaInset(edge: .bottom) {
                quickAddBar
            }
        }
        .navigationTitle(sectionMeta.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .searchable(text: $searchText, prompt: loc.t("search_placeholder"))
        .onAppear {
            if !hasAppliedDefaultSort {
                sortOption = TaskSortOption(rawValue: defaultSortRaw) ?? .smart
                hasAppliedDefaultSort = true
            }
        }
        .alert(loc.t("confirm_delete_title"), isPresented: Binding(
            get: { pendingDeleteTask != nil },
            set: { if !$0 { pendingDeleteTask = nil } }
        )) {
            Button(loc.t("cancel"), role: .cancel) {
                pendingDeleteTask = nil
            }
            Button(loc.t("delete"), role: .destructive) {
                if let task = pendingDeleteTask {
                    performDelete(task)
                }
                pendingDeleteTask = nil
            }
        } message: {
            Text(loc.t("confirm_delete_message"))
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if isCompactWidth {
                    Menu {
                        sortMenuContent
                        Divider()
                        themeMenuContent
                        Divider()
                        Button(action: onOpenSettings) {
                            Label(loc.t("settings"), systemImage: "gearshape.fill")
                        }
                    } label: {
                        Label(loc.t("settings"), systemImage: "ellipsis.circle")
                    }

                    Button(action: onOpenNewTask) {
                        Label(loc.t("new_task"), systemImage: "plus")
                    }
                } else {
                    Menu {
                        sortMenuContent
                    } label: {
                        Label(loc.t("sort_by"), systemImage: "arrow.up.arrow.down.circle")
                    }

                    Menu {
                        themeMenuContent
                    } label: {
                        Label(loc.t("theme"), systemImage: theme.symbolName)
                    }

                    Button(action: onOpenSettings) {
                        Label(loc.t("settings"), systemImage: "gearshape.fill")
                    }

                    Button(action: onOpenNewTask) {
                        Label(loc.t("new_task"), systemImage: "plus")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var sortMenuContent: some View {
        Picker(loc.t("sort_by"), selection: $sortOption) {
            ForEach(TaskSortOption.allCases) { option in
                Label(option.title(loc), systemImage: option.symbolName).tag(option)
            }
        }

        if visibleTasks.contains(where: { !$0.isCompleted }) {
            Divider()
            Button {
                completeAllVisible()
            } label: {
                Label(loc.t("complete_all_visible"), systemImage: "checkmark.circle.fill")
            }
        }

        if completedCount > 0 {
            Divider()
            Button(role: .destructive) {
                clearCompletedInScope()
            } label: {
                Label(loc.t("clear_completed", completedCount), systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private var themeMenuContent: some View {
        Picker(loc.t("theme"), selection: $theme) {
            ForEach(AppTheme.allCases) { option in
                Label(loc.t(option.titleKey), systemImage: option.symbolName).tag(option)
            }
        }
    }

    private var summaryHeader: some View {
        let total = scopedTasks.count
        let progress = total > 0 ? Double(completedCount) / Double(total) : 0

        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(sectionMeta.color.gradient)
                    .frame(width: 38, height: 38)
                Image(systemName: sectionMeta.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(sectionMeta.title)
                    .font(AppFonts.sectionHeader(density))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                HStack(spacing: 8) {
                    Label(loc.t("open_count", activeCount), systemImage: "circle.dotted")
                    Label(loc.t("done_count", completedCount), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    if overdueCount > 0 {
                        Label(loc.t("overdue_count", overdueCount), systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
                .font(AppFonts.pill(density))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(sectionMeta.color.opacity(0.2), lineWidth: 4.5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(sectionMeta.color.gradient, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.4), value: progress)

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 10, weight: .bold))
                    .monospacedDigit()
            }
            .frame(width: 40, height: 40)
        }
        .padding(12)
        .themedCard(
            theme: theme,
            colorScheme: colorScheme,
            cornerRadius: 16,
            tint: sectionMeta.color.opacity(0.18)
        )
    }

    private var filterBar: some View {
        AdaptiveGlassContainer(theme: theme, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if case .smart(.completed) = selection {
                        EmptyView()
                    } else {
                        ForEach(TaskFilterOption.allCases) { option in
                            let selected = filterOption == option
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    filterOption = option
                                }
                            } label: {
                                Label(option.title(loc), systemImage: option.symbolName)
                                    .font(AppFonts.caption(density).weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                    .foregroundStyle(selected ? (theme.isGlass ? Color.white : Color.accentColor) : .secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .themedCapsule(
                                        theme: theme,
                                        colorScheme: colorScheme,
                                        tint: selected ? Color.accentColor.opacity(0.45) : nil,
                                        interactive: true
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: searchText.isEmpty ? sectionMeta.icon : "magnifyingglass")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(sectionMeta.color.gradient)
                .padding(14)
                .themedCard(theme: theme, colorScheme: colorScheme, cornerRadius: 20, tint: sectionMeta.color.opacity(0.15))

            Text(searchText.isEmpty ? loc.t("empty_title") : loc.t("empty_search_title"))
                .font(AppFonts.detailTitle(density))

            Text(searchText.isEmpty ? loc.t("empty_subtitle") : loc.t("empty_search_subtitle"))
                .font(AppFonts.taskNotes(density))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)

            if searchText.isEmpty {
                Button(action: onOpenNewTask) {
                    Label(loc.t("create_task"), systemImage: "plus")
                        .font(AppFonts.body(density).weight(.semibold))
                }
                .themedActionButtonStyle(theme: theme, prominent: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    private var quickAddBar: some View {
        AdaptiveGlassContainer(theme: theme, spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundStyle(sectionMeta.color)

                    TextField(loc.t("quick_add_placeholder", sectionMeta.title), text: $quickAddTitle)
                        .font(AppFonts.body(density))
                        .textFieldStyle(.plain)
                        .focused($quickAddFocused)
                        .submitLabel(.done)
                        .onSubmit(submitQuickAdd)

                    if !quickAddTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button(action: submitQuickAdd) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .themedCapsule(theme: theme, colorScheme: colorScheme, interactive: true)

                Button(action: onOpenNewTask) {
                    Image(systemName: "square.and.pencil")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 36, height: 36)
                }
                .themedActionButtonStyle(theme: theme, prominent: true)
                .accessibilityLabel(loc.t("new_task"))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private func taskContextMenu(for task: TaskItem) -> some View {
        Button {
            TaskDatabaseService.toggleCompletion(for: task, in: modelContext)
        } label: {
            Label(
                task.isCompleted ? loc.t("mark_incomplete") : loc.t("mark_complete"),
                systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark.circle"
            )
        }

        Button {
            task.isFlagged.toggle()
            task.updatedAt = Date()
            try? modelContext.save()
        } label: {
            Label(
                task.isFlagged ? loc.t("remove_flag") : loc.t("flag_task"),
                systemImage: task.isFlagged ? "flag.slash" : "flag"
            )
        }

        Menu {
            Button {
                TaskDatabaseService.reschedule(task, option: .today, in: modelContext)
            } label: {
                Label(loc.t("smart_today"), systemImage: "calendar.circle")
            }
            Button {
                TaskDatabaseService.reschedule(task, option: .tomorrow, in: modelContext)
            } label: {
                Label(loc.t("tomorrow"), systemImage: "sunrise")
            }
            Button {
                TaskDatabaseService.reschedule(task, option: .nextWeek, in: modelContext)
            } label: {
                Label(loc.t("next_week"), systemImage: "calendar.badge.plus")
            }
            if task.dueDate != nil {
                Divider()
                Button {
                    TaskDatabaseService.reschedule(task, option: .clear, in: modelContext)
                } label: {
                    Label(loc.t("clear_date"), systemImage: "xmark.circle")
                }
            }
        } label: {
            Label(loc.t("quick_reschedule"), systemImage: "calendar.badge.clock")
        }

        Menu {
            ForEach(TaskPriority.allCases) { priority in
                Button {
                    task.priority = priority
                    try? modelContext.save()
                } label: {
                    Label(priority.title(loc), systemImage: priority.symbolName)
                }
            }
        } label: {
            Label(loc.t("priority"), systemImage: "exclamationmark.triangle")
        }

        Menu {
            Button(loc.t("smart_inbox")) {
                task.list = nil
                task.updatedAt = Date()
                try? modelContext.save()
            }
            ForEach(lists) { list in
                Button {
                    task.list = list
                    task.updatedAt = Date()
                    try? modelContext.save()
                } label: {
                    Label(loc.localizedListName(list.name), systemImage: list.iconName)
                }
            }
        } label: {
            Label(loc.t("move_to_list"), systemImage: "folder")
        }

        Button {
            let copy = TaskDatabaseService.duplicate(task, copyLabel: loc.t("copy_suffix"), in: modelContext)
            selectedTask = copy
        } label: {
            Label(loc.t("duplicate"), systemImage: "doc.on.doc")
        }

        Divider()

        Button(role: .destructive) {
            requestDelete(task)
        } label: {
            Label(loc.t("delete_task"), systemImage: "trash")
        }
    }

    private func submitQuickAdd() {
        let trimmed = quickAddTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        var dueDate: Date?
        var flagged = false
        var list: TaskList?
        var tags: [String] = []

        switch selection {
        case .smart(.today):
            dueDate = Date()
        case .smart(.upcoming):
            dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
        case .smart(.flagged):
            flagged = true
        case .smart(.all), .smart(.inbox), .smart(.completed):
            break
        case .list(let listID):
            list = lists.first { $0.id == listID }
        case .tag(let tag):
            tags = [tag]
        }

        let defaultPriority = TaskPriority(rawValue: defaultPriorityRaw) ?? .none
        let newTask = TaskItem(
            title: trimmed,
            dueDate: dueDate,
            priority: defaultPriority,
            isFlagged: flagged,
            tags: tags,
            list: list
        )
        modelContext.insert(newTask)
        try? modelContext.save()

        quickAddTitle = ""
        selectedTask = newTask
    }

    private func completeAllVisible() {
        for task in visibleTasks where !task.isCompleted {
            TaskDatabaseService.toggleCompletion(for: task, in: modelContext)
        }
    }

    private func requestDelete(_ task: TaskItem) {
        if confirmBeforeDelete {
            pendingDeleteTask = task
        } else {
            performDelete(task)
        }
    }

    private func performDelete(_ task: TaskItem) {
        if selectedTask?.id == task.id {
            selectedTask = nil
        }
        modelContext.delete(task)
        try? modelContext.save()
    }

    private func clearCompletedInScope() {
        let completed = scopedTasks.filter { $0.isCompleted }
        for task in completed {
            if selectedTask?.id == task.id {
                selectedTask = nil
            }
            modelContext.delete(task)
        }
        try? modelContext.save()
    }
}
