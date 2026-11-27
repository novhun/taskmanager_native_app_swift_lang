import SwiftUI

enum TaskPriority: Int, CaseIterable, Identifiable, Codable, Comparable {
    case none = 0
    case low = 1
    case medium = 2
    case high = 3
    case urgent = 4

    var id: Int { rawValue }

    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var titleKey: String {
        switch self {
        case .none: "priority_none"
        case .low: "priority_low"
        case .medium: "priority_medium"
        case .high: "priority_high"
        case .urgent: "priority_urgent"
        }
    }

    var badgeKey: String {
        switch self {
        case .none: ""
        case .low: "priority_badge_low"
        case .medium: "priority_badge_medium"
        case .high: "priority_badge_high"
        case .urgent: "priority_badge_urgent"
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        loc.t(titleKey)
    }

    func badgeText(_ loc: LocalizationManager) -> String {
        badgeKey.isEmpty ? "" : loc.t(badgeKey)
    }

    var symbolName: String {
        switch self {
        case .none: "minus"
        case .low: "arrow.down.circle.fill"
        case .medium: "equal.circle.fill"
        case .high: "exclamationmark.circle.fill"
        case .urgent: "flame.fill"
        }
    }

    var color: Color {
        switch self {
        case .none: .secondary
        case .low: .teal
        case .medium: .blue
        case .high: .orange
        case .urgent: .red
        }
    }
}

enum TaskRecurrence: String, CaseIterable, Identifiable, Codable {
    case none
    case daily
    case weekly
    case monthly

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .none: "repeat_none"
        case .daily: "repeat_daily"
        case .weekly: "repeat_weekly"
        case .monthly: "repeat_monthly"
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        loc.t(titleKey)
    }

    var symbolName: String {
        switch self {
        case .none: "arrow.trianglehead.2.clockwise"
        case .daily: "sun.max"
        case .weekly: "calendar.badge.clock"
        case .monthly: "calendar"
        }
    }

    func nextDate(from date: Date) -> Date {
        let calendar = Calendar.current
        switch self {
        case .none:
            return date
        case .daily:
            return calendar.date(byAdding: .day, value: 1, to: date) ?? date
        case .weekly:
            return calendar.date(byAdding: .weekOfYear, value: 1, to: date) ?? date
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date) ?? date
        }
    }
}

enum SmartList: String, CaseIterable, Identifiable, Hashable {
    case today
    case upcoming
    case flagged
    case all
    case inbox
    case completed

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .today: "smart_today"
        case .upcoming: "smart_upcoming"
        case .flagged: "smart_flagged"
        case .all: "smart_all"
        case .inbox: "smart_inbox"
        case .completed: "smart_completed"
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        loc.t(titleKey)
    }

    var symbolName: String {
        switch self {
        case .today: "calendar.circle.fill"
        case .upcoming: "calendar.badge.clock"
        case .flagged: "flag.circle.fill"
        case .all: "tray.full.fill"
        case .inbox: "tray.fill"
        case .completed: "checkmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .today: .blue
        case .upcoming: .red
        case .flagged: .orange
        case .all: .indigo
        case .inbox: .teal
        case .completed: .green
        }
    }
}

enum SidebarSelection: Hashable {
    case smart(SmartList)
    case list(UUID)
    case tag(String)
}

enum TaskSortOption: String, CaseIterable, Identifiable {
    case smart
    case dueDate
    case priority
    case title
    case newest

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .smart: "sort_smart"
        case .dueDate: "sort_due_date"
        case .priority: "sort_priority"
        case .title: "sort_title"
        case .newest: "sort_newest"
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        loc.t(titleKey)
    }

    var symbolName: String {
        switch self {
        case .smart: "sparkles"
        case .dueDate: "calendar"
        case .priority: "exclamationmark.triangle"
        case .title: "textformat.abc"
        case .newest: "clock"
        }
    }
}

enum TaskFilterOption: String, CaseIterable, Identifiable {
    case all
    case active
    case completed
    case highPriority

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .all: "filter_all"
        case .active: "filter_active"
        case .completed: "filter_completed"
        case .highPriority: "filter_priority"
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        loc.t(titleKey)
    }

    var symbolName: String {
        switch self {
        case .all: "line.3.horizontal.decrease.circle"
        case .active: "circle"
        case .completed: "checkmark.circle"
        case .highPriority: "flame"
        }
    }
}

struct ListColorOption: Identifiable, Hashable {
    let id: String
    let name: String
    let hex: String

    var color: Color {
        Color(hex: hex)
    }

    static let presets: [ListColorOption] = [
        ListColorOption(id: "blue", name: "Ocean", hex: "#2563EB"),
        ListColorOption(id: "indigo", name: "Indigo", hex: "#4F46E5"),
        ListColorOption(id: "purple", name: "Violet", hex: "#7C3AED"),
        ListColorOption(id: "pink", name: "Rose", hex: "#DB2777"),
        ListColorOption(id: "red", name: "Coral", hex: "#DC2626"),
        ListColorOption(id: "orange", name: "Amber", hex: "#EA580C"),
        ListColorOption(id: "green", name: "Emerald", hex: "#16A34A"),
        ListColorOption(id: "teal", name: "Teal", hex: "#0D9488")
    ]
}

enum ListSymbolCatalog {
    static let symbols: [String] = [
        "list.bullet",
        "briefcase.fill",
        "house.fill",
        "cart.fill",
        "book.fill",
        "graduationcap.fill",
        "heart.fill",
        "star.fill",
        "sparkles",
        "bolt.fill",
        "hammer.fill",
        "laptopcomputer",
        "airplane",
        "figure.run",
        "creditcard.fill",
        "gift.fill",
        "music.note",
        "camera.fill",
        "leaf.fill",
        "folder.fill"
    ]
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        } else {
            r = 0.2
            g = 0.5
            b = 0.95
        }
        self.init(red: r, green: g, blue: b)
    }
}
