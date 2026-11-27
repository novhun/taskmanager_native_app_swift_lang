import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        MainRootView()
    }
}

#Preview {
    ContentView()
        .environment(LocalizationManager())
        .modelContainer(for: [TaskItem.self, TaskList.self, SubTaskItem.self], inMemory: true)
}
