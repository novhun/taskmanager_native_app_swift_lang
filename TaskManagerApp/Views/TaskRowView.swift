import SwiftUI
import SwiftData

struct TaskRowView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LocalizationManager.self) private var loc

    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue
    @AppStorage("showNotesPreview") private var showNotesPreview: Bool = true

    let task: TaskItem
    let theme: AppTheme
    let showListBadge: Bool
    let isSelected: Bool
    let onToggleComplete: () -> Void
    let onSelect: () -> Void

    private var density: AppTextDensity {
        AppTextDensity(rawValue: textDensityRaw) ?? .standard
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            completionButton
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(task.title.isEmpty ? loc.t("untitled_task") : task.title)
                        .font(AppFonts.taskTitle(density))
                        .strikethrough(task.isCompleted, color: .secondary)
                        .foregroundStyle(task.isCompleted ? .secondary : .primary)
                        .lineLimit(2)

                    Spacer(minLength: 4)

                    if task.isFlagged {
                        Image(systemName: "flag.fill")
                            .font(AppFonts.pill(density).weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }

                if showNotesPreview && !task.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(task.notes)
                        .font(AppFonts.taskNotes(density))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if hasMetadata {
                    metadataRow
                        .padding(.top, 1)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onSelect()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .themedCard(
            theme: theme,
            colorScheme: colorScheme,
            cornerRadius: 14,
            tint: isSelected ? Color.accentColor.opacity(0.28) : nil,
            interactive: true
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.accentColor.opacity(theme.isGlass ? 0.85 : 0.7), lineWidth: 1.5)
            }
        }
    }

    private var completionButton: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                onToggleComplete()
            }
        } label: {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(completionColor)
                .symbolEffect(.bounce, value: task.isCompleted)
                .frame(width: 24, height: 24)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(task.isCompleted ? loc.t("mark_incomplete") : loc.t("mark_complete"))
    }

    private var completionColor: Color {
        if task.isCompleted {
            return .green
        }
        if task.priority != .none {
            return task.priority.color
        }
        return task.list?.color ?? .secondary
    }

    private var hasMetadata: Bool {
        task.dueDate != nil
        || task.priority != .none
        || !task.subtasks.isEmpty
        || task.recurrence != .none
        || (showListBadge && task.list != nil)
        || !task.tags.isEmpty
    }

    private var metadataRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                if let formattedDue = task.formattedDueDate(loc) {
                    MetadataPill(
                        icon: task.isOverdue ? "exclamationmark.triangle.fill" : "calendar",
                        text: formattedDue,
                        color: task.isOverdue ? .red : (task.isDueToday ? (theme.isGlass ? .cyan : .blue) : .secondary),
                        theme: theme,
                        density: density
                    )
                }

                if task.priority != .none {
                    MetadataPill(
                        icon: task.priority.symbolName,
                        text: task.priority.badgeText(loc),
                        color: task.priority.color,
                        theme: theme,
                        density: density
                    )
                }

                if !task.subtasks.isEmpty {
                    MetadataPill(
                        icon: "checklist",
                        text: "\(task.completedSubtaskCount)/\(task.subtasks.count)",
                        color: task.completedSubtaskCount == task.subtasks.count ? .green : .secondary,
                        theme: theme,
                        density: density
                    )
                }

                if task.recurrence != .none {
                    MetadataPill(
                        icon: "repeat",
                        text: task.recurrence.title(loc),
                        color: theme.isGlass ? Color(red: 0.78, green: 0.62, blue: 1.0) : .purple,
                        theme: theme,
                        density: density
                    )
                }

                if showListBadge, let list = task.list {
                    MetadataPill(
                        icon: list.iconName,
                        text: loc.localizedListName(list.name),
                        color: list.color,
                        theme: theme,
                        density: density
                    )
                }

                ForEach(task.tags, id: \.self) { tag in
                    MetadataPill(
                        icon: "number",
                        text: loc.localizedTagName(tag),
                        color: theme.isGlass ? Color(red: 0.68, green: 0.72, blue: 1.0) : .indigo,
                        theme: theme,
                        density: density
                    )
                }
            }
        }
    }
}

struct MetadataPill: View {
    let icon: String
    let text: String
    let color: Color
    let theme: AppTheme
    let density: AppTextDensity

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
            Text(text)
                .font(AppFonts.pill(density))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(
            color.opacity(theme.isGlass ? 0.24 : 0.12),
            in: Capsule()
        )
    }
}
