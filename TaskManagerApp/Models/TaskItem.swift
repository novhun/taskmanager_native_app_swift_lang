import Foundation
import SwiftData

@Model
final class TaskItem {
    var id: UUID = UUID()
    var title: String = ""
    var notes: String = ""
    var isCompleted: Bool = false
    var completedAt: Date?
    var dueDate: Date?
    var hasTime: Bool = false
    var priorityRaw: Int = TaskPriority.none.rawValue
    var isFlagged: Bool = false
    var recurrenceRaw: String = TaskRecurrence.none.rawValue
    var tags: [String] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var sortOrder: Int = 0

    var list: TaskList?

    @Relationship(deleteRule: .cascade, inverse: \SubTaskItem.parentTask)
    var subtasks: [SubTaskItem] = []

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        dueDate: Date? = nil,
        hasTime: Bool = false,
        priority: TaskPriority = .none,
        isFlagged: Bool = false,
        recurrence: TaskRecurrence = .none,
        tags: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        sortOrder: Int = 0,
        list: TaskList? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.dueDate = dueDate
        self.hasTime = hasTime
        self.priorityRaw = priority.rawValue
        self.isFlagged = isFlagged
        self.recurrenceRaw = recurrence.rawValue
        self.tags = tags
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sortOrder = sortOrder
        self.list = list
    }

    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .none }
        set {
            priorityRaw = newValue.rawValue
            updatedAt = Date()
        }
    }

    var recurrence: TaskRecurrence {
        get { TaskRecurrence(rawValue: recurrenceRaw) ?? .none }
        set {
            recurrenceRaw = newValue.rawValue
            updatedAt = Date()
        }
    }

    var sortedSubtasks: [SubTaskItem] {
        subtasks.sorted {
            if $0.sortOrder != $1.sortOrder {
                return $0.sortOrder < $1.sortOrder
            }
            return $0.createdAt < $1.createdAt
        }
    }

    var completedSubtaskCount: Int {
        subtasks.filter { $0.isCompleted }.count
    }

    var isDueToday: Bool {
        guard let dueDate else { return false }
        return Calendar.current.isDateInToday(dueDate)
    }

    var isOverdue: Bool {
        guard !isCompleted, let dueDate else { return false }
        let now = Date()
        if hasTime {
            return dueDate < now
        } else {
            let startOfToday = Calendar.current.startOfDay(for: now)
            return dueDate < startOfToday
        }
    }

    var isUpcoming: Bool {
        guard !isCompleted, let dueDate else { return false }
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return dueDate >= startOfToday
    }

    func formattedDueDate(_ loc: LocalizationManager) -> String? {
        guard let dueDate else { return nil }
        let calendar = Calendar.current
        if calendar.isDateInToday(dueDate) {
            if hasTime {
                return "\(loc.t("smart_today")), " + dueDate.formatted(date: .omitted, time: .shortened)
            }
            return loc.t("smart_today")
        } else if calendar.isDateInTomorrow(dueDate) {
            if hasTime {
                return "\(loc.t("tomorrow")), " + dueDate.formatted(date: .omitted, time: .shortened)
            }
            return loc.t("tomorrow")
        } else if calendar.isDateInYesterday(dueDate) {
            return loc.t("yesterday")
        } else {
            if hasTime {
                return dueDate.formatted(date: .abbreviated, time: .shortened)
            }
            return dueDate.formatted(date: .abbreviated, time: .omitted)
        }
    }
}
