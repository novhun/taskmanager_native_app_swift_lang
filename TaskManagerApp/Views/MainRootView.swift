import SwiftUI
import SwiftData

private enum IOSFooterTab: String, Hashable {
    case today
    case upcoming
    case all
    case lists
    case settings
}

struct MainRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(LocalizationManager.self) private var loc

    @Query(sort: [SortDescriptor(\TaskList.sortOrder), SortDescriptor(\TaskList.createdAt)])
    private var lists: [TaskList]

    @Query(sort: [SortDescriptor(\TaskItem.createdAt, order: .reverse)])
    private var tasks: [TaskItem]

    @AppStorage("appTheme") private var themeRaw: String = AppTheme.glass.rawValue
    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue

    @State private var sidebarSelection: SidebarSelection? = .smart(.today)
    @State private var iosTab: IOSFooterTab = .today
    @State private var iosListsPath: [SidebarSelection] = []
    @State private var selectedTask: TaskItem?
    @State private var compactDetailTask: TaskItem?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    @State private var showingNewTaskSheet: Bool = false
    @State private var showingNewListSheet: Bool = false
    @State private var showingSettingsSheet: Bool = false
    @State private var editingList: TaskList?

    private var theme: AppTheme {
        AppTheme(rawValue: themeRaw) ?? .glass
    }

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    private var themeBinding: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: themeRaw) ?? .glass },
            set: { themeRaw = $0.rawValue }
        )
    }

    private var textDensityBinding: Binding<AppTextDensity> {
        Binding(
            get: { AppTextDensity(rawValue: textDensityRaw) ?? .standard },
            set: { textDensityRaw = $0.rawValue }
        )
    }

    private var allTags: [String] {
        let combined = tasks.flatMap(\.tags)
        return Array(Set(combined)).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private var activeSelection: SidebarSelection {
        sidebarSelection ?? .smart(.today)
    }

    private var effectiveSelection: SidebarSelection {
        #if os(iOS)
        if horizontalSizeClass == .compact {
            switch iosTab {
            case .today:
                return .smart(.today)
            case .upcoming:
                return .smart(.upcoming)
            case .all:
                return .smart(.all)
            case .lists:
                return iosListsPath.last ?? .smart(.today)
            case .settings:
                return .smart(.today)
            }
        }
        #endif
        return activeSelection
    }

    private var todayActiveCount: Int {
        tasks.filter { !$0.isCompleted && ($0.isDueToday || $0.isOverdue) }.count
    }

    var body: some View {
        rootContent
        .preferredColorScheme(theme.preferredColorScheme)
        .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
        .onAppear {
            TaskDatabaseService.seedInitialDataIfNeeded(context: modelContext)
        }
        .onChange(of: tasks.count) { _, _ in
            if let current = selectedTask, !tasks.contains(where: { $0.id == current.id }) {
                selectedTask = nil
            }
            if let compact = compactDetailTask, !tasks.contains(where: { $0.id == compact.id }) {
                compactDetailTask = nil
            }
        }
        .onChange(of: compactDetailTask?.id) { _, newID in
            if newID == nil {
                selectedTask = nil
            }
        }
        .onChange(of: lists.count) { _, _ in
            if case .list(let listID) = sidebarSelection,
               !lists.contains(where: { $0.id == listID }) {
                sidebarSelection = .smart(.today)
            }
            iosListsPath.removeAll { item in
                if case .list(let listID) = item {
                    return !lists.contains(where: { $0.id == listID })
                }
                return false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .taskFlowNewTask)) { _ in
            showingNewTaskSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .taskFlowNewList)) { _ in
            showingNewListSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .taskFlowOpenSettings)) { _ in
            #if os(iOS)
            if horizontalSizeClass == .compact {
                iosTab = .settings
            } else {
                showingSettingsSheet = true
            }
            #else
            showingSettingsSheet = true
            #endif
        }
        .sheet(isPresented: $showingNewTaskSheet) {
            newTaskSheet
                .environment(loc)
                .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
        }
        .sheet(isPresented: $showingNewListSheet) {
            ListEditorSheet(
                existingList: nil,
                theme: theme,
                nextSortOrder: (lists.map(\.sortOrder).max() ?? -1) + 1
            )
            .environment(loc)
            .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
        }
        .sheet(item: $editingList) { list in
            ListEditorSheet(
                existingList: list,
                theme: theme,
                nextSortOrder: list.sortOrder
            )
            .environment(loc)
            .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
        }
        .sheet(isPresented: $showingSettingsSheet) {
            NavigationStack {
                SettingsView(
                    tasks: tasks,
                    lists: lists,
                    theme: themeBinding,
                    textDensity: textDensityBinding,
                    showsDoneButton: true
                )
            }
            .environment(loc)
            .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
            .preferredColorScheme(theme.preferredColorScheme)
            #if os(macOS)
            .frame(minWidth: 500, minHeight: 620)
            #endif
        }
        .sheet(item: $compactDetailTask) { task in
            NavigationStack {
                TaskDetailView(
                    task: task,
                    lists: lists,
                    existingTags: allTags,
                    theme: theme,
                    onDuplicate: { copy in
                        selectedTask = copy
                        compactDetailTask = copy
                    },
                    onDelete: { taskToDelete in
                        compactDetailTask = nil
                        deleteTask(taskToDelete)
                    }
                )
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(loc.t("done")) {
                            compactDetailTask = nil
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .environment(loc)
            .environment(\.locale, Locale(identifier: loc.language.localeIdentifier))
            .preferredColorScheme(theme.preferredColorScheme)
        }
    }

    private var rootContent: some View {
        #if os(iOS)
        Group {
            if horizontalSizeClass == .compact {
                iosFooterMenuLayout
            } else {
                splitViewLayout
            }
        }
        #else
        splitViewLayout
        #endif
    }

    #if os(iOS)
    private var iosFooterMenuLayout: some View {
        TabView(selection: $iosTab) {
            Tab(loc.t("smart_today"), systemImage: SmartList.today.symbolName, value: IOSFooterTab.today) {
                NavigationStack {
                    taskListPage(for: .smart(.today))
                }
            }
            .badge(todayActiveCount)

            Tab(loc.t("smart_upcoming"), systemImage: SmartList.upcoming.symbolName, value: IOSFooterTab.upcoming) {
                NavigationStack {
                    taskListPage(for: .smart(.upcoming))
                }
            }

            Tab(loc.t("tab_all"), systemImage: SmartList.all.symbolName, value: IOSFooterTab.all) {
                NavigationStack {
                    taskListPage(for: .smart(.all))
                }
            }

            Tab(loc.t("tab_lists"), systemImage: "folder.fill", value: IOSFooterTab.lists) {
                NavigationStack(path: $iosListsPath) {
                    SidebarView(
                        tasks: tasks,
                        lists: lists,
                        allTags: allTags,
                        selection: $sidebarSelection,
                        theme: themeBinding,
                        usesNavigationLinks: true,
                        onNewList: { showingNewListSheet = true },
                        onNewTask: { showingNewTaskSheet = true },
                        onEditList: { list in editingList = list },
                        onDeleteList: deleteList,
                        onOpenSettings: { iosTab = .settings }
                    )
                    .navigationDestination(for: SidebarSelection.self) { target in
                        taskListPage(for: target)
                    }
                }
            }

            Tab(loc.t("settings"), systemImage: "gearshape.fill", value: IOSFooterTab.settings) {
                NavigationStack {
                    SettingsView(
                        tasks: tasks,
                        lists: lists,
                        theme: themeBinding,
                        textDensity: textDensityBinding,
                        showsDoneButton: false
                    )
                }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
    #endif

    private var splitViewLayout: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(
                tasks: tasks,
                lists: lists,
                allTags: allTags,
                selection: $sidebarSelection,
                theme: themeBinding,
                onNewList: { showingNewListSheet = true },
                onEditList: { list in editingList = list },
                onDeleteList: deleteList,
                onOpenSettings: { showingSettingsSheet = true }
            )
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 230, ideal: 265, max: 320)
            #endif
        } content: {
            taskListPage(for: activeSelection)
                #if os(macOS)
                .navigationSplitViewColumnWidth(min: 340, ideal: 440)
                #endif
        } detail: {
            if let task = selectedTask, tasks.contains(where: { $0.id == task.id }) {
                TaskDetailView(
                    task: task,
                    lists: lists,
                    existingTags: allTags,
                    theme: theme,
                    onDuplicate: { copy in
                        selectedTask = copy
                    },
                    onDelete: deleteTask
                )
            } else {
                detailPlaceholder
            }
        }
    }

    private func taskListPage(for targetSelection: SidebarSelection) -> some View {
        TaskListView(
            selection: targetSelection,
            allTasks: tasks,
            lists: lists,
            selectedTask: $selectedTask,
            theme: themeBinding,
            onOpenNewTask: { showingNewTaskSheet = true },
            onOpenTaskDetail: { task in
                #if os(iOS)
                if horizontalSizeClass == .compact {
                    compactDetailTask = task
                }
                #endif
            },
            onOpenSettings: {
                #if os(iOS)
                if horizontalSizeClass == .compact {
                    iosTab = .settings
                } else {
                    showingSettingsSheet = true
                }
                #else
                showingSettingsSheet = true
                #endif
            }
        )
    }

    private var detailPlaceholder: some View {
        ZStack {
            ThemeBackdropView(theme: theme)

            VStack(spacing: 12) {
                Image(systemName: "checklist")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Color.accentColor.gradient)
                    .padding(16)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                Text(loc.t("select_task_title"))
                    .font(AppFonts.detailTitle(density))

                Text(loc.t("select_task_subtitle"))
                    .font(AppFonts.taskNotes(density))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 300)

                Button {
                    showingNewTaskSheet = true
                } label: {
                    Label(loc.t("new_task"), systemImage: "plus")
                        .font(AppFonts.body(density).weight(.semibold))
                }
                .themedActionButtonStyle(theme: theme, prominent: true)
                .padding(.top, 4)
            }
            .padding()
        }
    }

    @ViewBuilder
    private var newTaskSheet: some View {
        let defaults = newTaskDefaults()
        NewTaskSheet(
            lists: lists,
            existingTags: allTags,
            defaultList: defaults.list,
            defaultDueDate: defaults.dueDate,
            defaultFlagged: defaults.flagged,
            defaultTag: defaults.tag,
            theme: theme
        ) { created in
            selectedTask = created
        }
    }

    private func newTaskDefaults() -> (list: TaskList?, dueDate: Date?, flagged: Bool, tag: String?) {
        switch effectiveSelection {
        case .smart(.today):
            return (nil, Date(), false, nil)
        case .smart(.upcoming):
            return (nil, Calendar.current.date(byAdding: .day, value: 1, to: Date()), false, nil)
        case .smart(.flagged):
            return (nil, nil, true, nil)
        case .smart(.all), .smart(.inbox), .smart(.completed):
            return (nil, nil, false, nil)
        case .list(let listID):
            return (lists.first { $0.id == listID }, nil, false, nil)
        case .tag(let tag):
            return (nil, nil, false, tag)
        }
    }

    private func deleteList(_ list: TaskList) {
        if case .list(let selectedID) = sidebarSelection, selectedID == list.id {
            sidebarSelection = .smart(.today)
        }
        iosListsPath.removeAll { item in
            if case .list(let pathID) = item {
                return pathID == list.id
            }
            return false
        }
        modelContext.delete(list)
        try? modelContext.save()
    }

    private func deleteTask(_ task: TaskItem) {
        if selectedTask?.id == task.id {
            selectedTask = nil
        }
        modelContext.delete(task)
        try? modelContext.save()
    }
}

extension Notification.Name {
    static let taskFlowNewTask = Notification.Name("taskFlowNewTask")
    static let taskFlowNewList = Notification.Name("taskFlowNewList")
    static let taskFlowOpenSettings = Notification.Name("taskFlowOpenSettings")
}
