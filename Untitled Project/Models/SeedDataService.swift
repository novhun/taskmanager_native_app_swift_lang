import Foundation
import SwiftData

enum RescheduleOption {
    case today
    case tomorrow
    case nextWeek
    case clear
}

enum TaskDatabaseService {
    private static let seededKey = "hasSeededTaskManagerDatabase_v1"

    static func seedInitialDataIfNeeded(context: ModelContext) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: seededKey) else { return }

        let existingLists = (try? context.fetch(FetchDescriptor<TaskList>())) ?? []
        let existingTasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        guard existingLists.isEmpty && existingTasks.isEmpty else {
            defaults.set(true, forKey: seededKey)
            return
        }

        insertSampleData(context: context)
        defaults.set(true, forKey: seededKey)
    }

    static func insertSampleData(context: ModelContext) {
        let workList = TaskList(
            name: "Work",
            iconName: "briefcase.fill",
            colorHex: "#4F46E5",
            sortOrder: 0
        )
        let personalList = TaskList(
            name: "Personal",
            iconName: "house.fill",
            colorHex: "#2563EB",
            sortOrder: 1
        )
        let errandsList = TaskList(
            name: "Errands",
            iconName: "cart.fill",
            colorHex: "#0D9488",
            sortOrder: 2
        )

        context.insert(workList)
        context.insert(personalList)
        context.insert(errandsList)

        let calendar = Calendar.current
        let now = Date()
        let todayAfternoon = calendar.date(bySettingHour: 16, minute: 30, second: 0, of: now) ?? now
        let tomorrowMorning = calendar.date(byAdding: .day, value: 1, to: calendar.date(bySettingHour: 10, minute: 0, second: 0, of: now) ?? now) ?? now
        let nextWeek = calendar.date(byAdding: .day, value: 4, to: now) ?? now

        let t1 = TaskItem(
            title: "Prepare Q4 product roadmap presentation",
            notes: "Highlight multi-platform milestones for Mac, iPad, and iPhone.",
            dueDate: todayAfternoon,
            hasTime: true,
            priority: .urgent,
            isFlagged: true,
            tags: ["Roadmap", "Design"],
            sortOrder: 0,
            list: workList
        )
        context.insert(t1)

        let s1 = SubTaskItem(title: "Finalize architecture slides", isCompleted: true, sortOrder: 0, parentTask: t1)
        let s2 = SubTaskItem(title: "Review metrics with team", isCompleted: false, sortOrder: 1, parentTask: t1)
        let s3 = SubTaskItem(title: "Export PDF handout", isCompleted: false, sortOrder: 2, parentTask: t1)
        context.insert(s1)
        context.insert(s2)
        context.insert(s3)

        let t2 = TaskItem(
            title: "Evening 5km run & stretch",
            notes: "Keep pace steady and hydrate afterwards.",
            dueDate: now,
            hasTime: false,
            priority: .medium,
            isFlagged: false,
            recurrence: .daily,
            tags: ["Health"],
            sortOrder: 1,
            list: personalList
        )
        context.insert(t2)

        let t3 = TaskItem(
            title: "Pick up fresh coffee beans & groceries",
            notes: "Oat milk, espresso roast, avocados, sourdough.",
            dueDate: tomorrowMorning,
            hasTime: true,
            priority: .low,
            isFlagged: false,
            tags: ["Shopping"],
            sortOrder: 2,
            list: errandsList
        )
        context.insert(t3)

        let t4 = TaskItem(
            title: "Audit SwiftData backup & sync plan",
            notes: "Verify local persistence across launches and test export.",
            dueDate: nextWeek,
            hasTime: false,
            priority: .high,
            isFlagged: true,
            tags: ["Engineering"],
            sortOrder: 3,
            list: workList
        )
        context.insert(t4)

        let t5 = TaskItem(
            title: "Read 20 pages of design book",
            notes: "Take notes on spatial depth and Liquid Glass hierarchy.",
            isCompleted: true,
            completedAt: now,
            dueDate: now,
            hasTime: false,
            priority: .low,
            tags: ["Reading"],
            sortOrder: 4,
            list: personalList
        )
        context.insert(t5)

        try? context.save()
    }

    static func toggleCompletion(for task: TaskItem, in context: ModelContext) {
        let completing = !task.isCompleted
        task.isCompleted = completing
        task.completedAt = completing ? Date() : nil
        task.updatedAt = Date()

        if completing && task.recurrence != .none {
            let baseDate = task.dueDate ?? Date()
            let nextDue = task.recurrence.nextDate(from: baseDate)
            let nextTask = TaskItem(
                title: task.title,
                notes: task.notes,
                isCompleted: false,
                dueDate: nextDue,
                hasTime: task.hasTime,
                priority: task.priority,
                isFlagged: task.isFlagged,
                recurrence: task.recurrence,
                tags: task.tags,
                sortOrder: task.sortOrder,
                list: task.list
            )
            context.insert(nextTask)

            for sub in task.sortedSubtasks {
                let copySub = SubTaskItem(
                    title: sub.title,
                    isCompleted: false,
                    sortOrder: sub.sortOrder,
                    parentTask: nextTask
                )
                context.insert(copySub)
            }
        }

        try? context.save()
    }

    static func reschedule(_ task: TaskItem, option: RescheduleOption, in context: ModelContext) {
        let calendar = Calendar.current
        let now = Date()
        switch option {
        case .today:
            task.dueDate = now
        case .tomorrow:
            task.dueDate = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        case .nextWeek:
            task.dueDate = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        case .clear:
            task.dueDate = nil
            task.hasTime = false
        }
        task.updatedAt = now
        try? context.save()
    }

    static func duplicate(_ task: TaskItem, copyLabel: String = "Copy", in context: ModelContext) -> TaskItem {
        let copy = TaskItem(
            title: "\(task.title) (\(copyLabel))",
            notes: task.notes,
            isCompleted: false,
            dueDate: task.dueDate,
            hasTime: task.hasTime,
            priority: task.priority,
            isFlagged: task.isFlagged,
            recurrence: task.recurrence,
            tags: task.tags,
            sortOrder: task.sortOrder + 1,
            list: task.list
        )
        context.insert(copy)

        for sub in task.sortedSubtasks {
            let copySub = SubTaskItem(
                title: sub.title,
                isCompleted: false,
                sortOrder: sub.sortOrder,
                parentTask: copy
            )
            context.insert(copySub)
        }

        try? context.save()
        return copy
    }

    static func clearAllCompleted(tasks: [TaskItem], context: ModelContext) {
        for task in tasks where task.isCompleted {
            context.delete(task)
        }
        try? context.save()
    }

    static func eraseAllData(tasks: [TaskItem], lists: [TaskList], context: ModelContext) {
        for task in tasks {
            context.delete(task)
        }
        for list in lists {
            context.delete(list)
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    static func exportBackupURL(tasks: [TaskItem], lists: [TaskList]) -> URL? {
        struct ExportSubtask: Codable {
            let title: String
            let isCompleted: Bool
        }
        struct ExportTask: Codable {
            let title: String
            let notes: String
            let isCompleted: Bool
            let dueDate: Date?
            let priority: String
            let isFlagged: Bool
            let recurrence: String
            let tags: [String]
            let listName: String?
            let subtasks: [ExportSubtask]
            let createdAt: Date
        }
        struct ExportBundle: Codable {
            let exportedAt: Date
            let listCount: Int
            let taskCount: Int
            let tasks: [ExportTask]
        }

        func priorityLabel(_ p: TaskPriority) -> String {
            switch p {
            case .none: "none"
            case .low: "low"
            case .medium: "medium"
            case .high: "high"
            case .urgent: "urgent"
            }
        }

        let payload = ExportBundle(
            exportedAt: Date(),
            listCount: lists.count,
            taskCount: tasks.count,
            tasks: tasks.map { task in
                ExportTask(
                    title: task.title,
                    notes: task.notes,
                    isCompleted: task.isCompleted,
                    dueDate: task.dueDate,
                    priority: priorityLabel(task.priority),
                    isFlagged: task.isFlagged,
                    recurrence: task.recurrence.rawValue,
                    tags: task.tags,
                    listName: task.list?.name,
                    subtasks: task.sortedSubtasks.map { ExportSubtask(title: $0.title, isCompleted: $0.isCompleted) },
                    createdAt: task.createdAt
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(payload) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("TaskFlow-Backup.json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
