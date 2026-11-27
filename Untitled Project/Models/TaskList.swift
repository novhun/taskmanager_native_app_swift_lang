import Foundation
import SwiftData
import SwiftUI

@Model
final class TaskList {
    var id: UUID = UUID()
    var name: String = ""
    var iconName: String = "list.bullet"
    var colorHex: String = "#2563EB"
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \TaskItem.list)
    var tasks: [TaskItem] = []

    init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "list.bullet",
        colorHex: String = "#2563EB",
        sortOrder: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    var color: Color {
        Color(hex: colorHex)
    }

    var activeTaskCount: Int {
        tasks.filter { !$0.isCompleted }.count
    }

    var completedTaskCount: Int {
        tasks.filter { $0.isCompleted }.count
    }
}
