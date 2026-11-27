import SwiftUI

struct SidebarView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc
    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue

    let tasks: [TaskItem]
    let lists: [TaskList]
    let allTags: [String]
    @Binding var selection: SidebarSelection?
    @Binding var theme: AppTheme
    var usesNavigationLinks: Bool = false

    let onNewList: () -> Void
    var onNewTask: (() -> Void)? = nil
    let onEditList: (TaskList) -> Void
    let onDeleteList: (TaskList) -> Void
    let onOpenSettings: () -> Void

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    var body: some View {
        ZStack {
            ThemeBackdropView(theme: theme)

            List(selection: $selection) {
                Section {
                    smartGrid
                        .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 8, trailing: 8))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    if lists.isEmpty {
                        Button(action: onNewList) {
                            Label(loc.t("create_first_list"), systemImage: "plus.circle.fill")
                                .font(AppFonts.body(density))
                                .foregroundStyle(Color.accentColor)
                        }
                    } else {
                        ForEach(lists) { list in
                            if usesNavigationLinks {
                                NavigationLink(value: SidebarSelection.list(list.id)) {
                                    listRowContent(list)
                                }
                                .contextMenu {
                                    listContextMenu(for: list)
                                }
                                #if os(iOS)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        onDeleteList(list)
                                    } label: {
                                        Label(loc.t("delete_list"), systemImage: "trash")
                                    }

                                    Button {
                                        onEditList(list)
                                    } label: {
                                        Label(loc.t("edit_list"), systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                }
                                #endif
                            } else {
                                listRowContent(list)
                                    .tag(SidebarSelection.list(list.id))
                                    .contextMenu {
                                        listContextMenu(for: list)
                                    }
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text(loc.t("my_lists"))
                        Spacer()
                        Button(action: onNewList) {
                            Image(systemName: "plus.circle.fill")
                                .font(.body)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(loc.t("add_list"))
                    }
                }

                if !allTags.isEmpty {
                    Section {
                        ForEach(allTags, id: \.self) { tag in
                            if usesNavigationLinks {
                                NavigationLink(value: SidebarSelection.tag(tag)) {
                                    tagRowContent(tag)
                                }
                            } else {
                                tagRowContent(tag)
                                    .tag(SidebarSelection.tag(tag))
                            }
                        }
                    } header: {
                        Text(loc.t("tags"))
                    }
                }

                Section {
                    themeSelectorRow
                        .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                } header: {
                    Text(loc.t("appearance"))
                }
            }
            .id(loc.language)
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.sidebar)
            #endif
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(loc.t(usesNavigationLinks ? "tab_lists" : "app_name"))
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if usesNavigationLinks {
                    Button(action: onNewList) {
                        Label(loc.t("new_list"), systemImage: "folder.badge.plus")
                    }

                    if let onNewTask {
                        Button(action: onNewTask) {
                            Label(loc.t("new_task"), systemImage: "plus")
                        }
                    }
                } else {
                    Button(action: onOpenSettings) {
                        Label(loc.t("settings"), systemImage: "gearshape.fill")
                    }
                }
            }
        }
    }

    private var smartGrid: some View {
        AdaptiveGlassContainer(theme: theme, spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(SmartList.allCases) { smart in
                    if usesNavigationLinks {
                        NavigationLink(value: SidebarSelection.smart(smart)) {
                            smartTileContent(smart: smart, isSelected: false)
                        }
                        .buttonStyle(.plain)
                    } else {
                        let isSelected = selection == .smart(smart)
                        Button {
                            selection = .smart(smart)
                        } label: {
                            smartTileContent(smart: smart, isSelected: isSelected)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func smartTileContent(smart: SmartList, isSelected: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ZStack {
                    Circle()
                        .fill(smart.color.gradient)
                        .frame(width: 28, height: 28)
                    Image(systemName: smart.symbolName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Spacer()

                Text("\(count(for: smart))")
                    .font(AppFonts.smartTileCount(density))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .monospacedDigit()
            }

            Text(smart.title(loc))
                .font(AppFonts.smartTileTitle(density))
                .foregroundStyle(isSelected ? .white : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .themedCard(
            theme: theme,
            colorScheme: colorScheme,
            cornerRadius: 14,
            tint: isSelected ? smart.color.opacity(0.65) : nil,
            interactive: true
        )
        .background {
            if isSelected && !theme.isGlass {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(smart.color.gradient)
            }
        }
    }

    private func listRowContent(_ list: TaskList) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(list.color.gradient)
                    .frame(width: 26, height: 26)
                Image(systemName: list.iconName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text(loc.localizedListName(list.name))
                .font(AppFonts.taskTitle(density))
                .lineLimit(1)

            Spacer()

            Text("\(list.activeTaskCount)")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.vertical, 2)
    }

    private func tagRowContent(_ tag: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "number.circle.fill")
                .font(.body)
                .foregroundStyle(theme.isGlass ? Color(red: 0.68, green: 0.72, blue: 1.0) : .indigo)
            Text(loc.localizedTagName(tag))
                .font(AppFonts.body(density))
                .lineLimit(1)
            Spacer()
            Text("\(activeCount(forTag: tag))")
                .font(AppFonts.caption(density).weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    @ViewBuilder
    private func listContextMenu(for list: TaskList) -> some View {
        Button {
            onEditList(list)
        } label: {
            Label(loc.t("edit_list"), systemImage: "pencil")
        }

        Button(role: .destructive) {
            onDeleteList(list)
        } label: {
            Label(loc.t("delete_list"), systemImage: "trash")
        }
    }

    private var themeSelectorRow: some View {
        AdaptiveGlassContainer(theme: theme, spacing: 6) {
            HStack(spacing: 6) {
                ForEach(AppTheme.allCases) { option in
                    let active = theme == option
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            theme = option
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: option.symbolName)
                                .font(.caption.weight(.semibold))
                            Text(loc.t(option.titleKey))
                                .font(AppFonts.pill(density).weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                        .foregroundStyle(active ? Color.accentColor : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .themedCard(
                            theme: theme,
                            colorScheme: colorScheme,
                            cornerRadius: 11,
                            tint: active ? Color.accentColor.opacity(0.32) : nil,
                            interactive: true
                        )
                        .overlay {
                            if active {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .stroke(Color.accentColor.opacity(0.8), lineWidth: 1.5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func count(for smart: SmartList) -> Int {
        switch smart {
        case .today:
            return tasks.filter { !$0.isCompleted && ($0.isDueToday || $0.isOverdue) }.count
        case .upcoming:
            return tasks.filter { !$0.isCompleted && $0.dueDate != nil }.count
        case .flagged:
            return tasks.filter { !$0.isCompleted && $0.isFlagged }.count
        case .all:
            return tasks.filter { !$0.isCompleted }.count
        case .inbox:
            return tasks.filter { !$0.isCompleted && $0.list == nil }.count
        case .completed:
            return tasks.filter { $0.isCompleted }.count
        }
    }

    private func activeCount(forTag tag: String) -> Int {
        tasks.filter { !$0.isCompleted && $0.tags.contains(tag) }.count
    }
}
