import SwiftUI
import SwiftData

@main
struct MyApp: App {
    @AppStorage("appTheme") private var themeRaw: String = AppTheme.glass.rawValue
    @AppStorage("appTextDensity") private var textDensityRaw: String = AppTextDensity.standard.rawValue
    @State private var localizationManager = LocalizationManager()

    private let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            TaskItem.self,
            TaskList.self,
            SubTaskItem.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(localizationManager)
        }
        .modelContainer(sharedModelContainer)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(localizationManager.t("new_task")) {
                    NotificationCenter.default.post(name: .taskFlowNewTask, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)

                Button(localizationManager.t("new_list")) {
                    NotificationCenter.default.post(name: .taskFlowNewList, object: nil)
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }

            CommandMenu(localizationManager.t("appearance")) {
                ForEach(AppTheme.allCases) { option in
                    Button {
                        themeRaw = option.rawValue
                    } label: {
                        HStack {
                            Label(localizationManager.t(option.titleKey), systemImage: option.symbolName)
                            if themeRaw == option.rawValue {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }

            CommandMenu(localizationManager.t("language")) {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        localizationManager.language = lang
                    } label: {
                        HStack {
                            Text(lang.nativeName)
                            if localizationManager.language == lang {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
        }

        #if os(macOS)
        Settings {
            MacSettingsRootView(
                themeRaw: $themeRaw,
                textDensityRaw: $textDensityRaw
            )
            .environment(localizationManager)
            .modelContainer(sharedModelContainer)
            .frame(minWidth: 500, minHeight: 600)
        }
        #endif
    }
}

#if os(macOS)
private struct MacSettingsRootView: View {
    @Query private var tasks: [TaskItem]
    @Query private var lists: [TaskList]
    @Binding var themeRaw: String
    @Binding var textDensityRaw: String

    private var themeBinding: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: themeRaw) ?? .glass },
            set: { themeRaw = $0.rawValue }
        )
    }

    private var densityBinding: Binding<AppTextDensity> {
        Binding(
            get: { AppTextDensity(rawValue: textDensityRaw) ?? .standard },
            set: { textDensityRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack {
            SettingsView(
                tasks: tasks,
                lists: lists,
                theme: themeBinding,
                textDensity: densityBinding,
                showsDoneButton: false
            )
        }
        .preferredColorScheme(themeBinding.wrappedValue.preferredColorScheme)
    }
}
#endif
