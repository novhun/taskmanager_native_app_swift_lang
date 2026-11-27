# TaskFlow (`Task Flow`)

A native multiplatform task manager built with **SwiftUI**, **SwiftData**, and **Liquid Glass**, supporting **iOS**, **iPadOS**, and **macOS** with full local persistence and live multi-language switching.

---

## Features

- **Local SwiftData Persistence**
  - Fully offline-first storage backed by `SwiftData` (`TaskItem`, `TaskList`, `SubTaskItem`).
  - Automatic first-launch sample data seeding, live database statistics, JSON backup export (`TaskFlow-Backup.json`), completed-task cleanup, and full reset.
- **Native Multiplatform UI**
  - Adaptive 3-column `NavigationSplitView` on **macOS** and **iPadOS**, transitioning cleanly to compact navigation + sheets on **iOS**.
  - Custom multiplatform App Icon and SF Symbols across all views.
- **Themes & Liquid Glass**
  - Switch seamlessly between **Auto**, **Light**, **Dark**, and **Glass** (`GlassEffectContainer`, `.glassEffect`, `.buttonStyle(.glass)` / `.glassProminent`).
- **Full Task Management**
  - **Smart Lists**: Today, Upcoming, Flagged, All Tasks, Inbox, Completed.
  - **Custom Lists**: Create and edit lists with 8 preset colors and 20 SF Symbol icons.
  - **Rich Task Inspector**: Notes, due dates with optional time, recurrence (`Never`, `Daily`, `Weekly`, `Monthly`), priority levels (`None`, `Low`, `Medium`, `High`, `Urgent`), flags, checklist subtasks with completion progress bar, and `#tags`.
  - **Fast Workflows**: Bottom quick-add bar, swipe actions (complete/reopen, flag, delete), context menus (quick reschedule, priority, move to list, duplicate), live search, status filtering, and multi-mode sorting.
- **Multi-Language Support (`en`, `km`, `zh`)**
  - Runtime language switching with zero restart required via JSON translation files:
    - **English** (`en.json`)
    - **Khmer / ភាសាខ្មែរ** (`km.json`)
    - **Simplified Chinese / 中文** (`zh.json`)
  - Includes localized Smart Lists, default **My Lists** (`Work`, `Personal`, `Errands`), default **Tags** (`Roadmap`, `Design`, `Health`, `Shopping`, `Engineering`, `Reading`), task actions, and Settings.
- **Settings & Typography Tuning**
  - Adjustable text size presets (**Compact**, **Standard**, **Large**) tuned for iOS and macOS readability.
  - Configurable default priority, default sort order, notes preview toggle, and delete confirmation prompt.
- **macOS Keyboard Shortcuts & Menu Bar**
  - `⌘N`: New Task
  - `⇧⌘L`: New List
  - `⌘,`: Settings window, plus Appearance and Language menu bar pickers.

---

## Project Structure

```text
Task Flow.xcodeproj
TaskManagerApp/
├── MyApp.swift                    # App entry point, SwiftData container, macOS commands & Settings
├── ContentView.swift              # Root content wrapper & Xcode preview
├── Assets.xcassets/               # Multiplatform AppIcon & AccentColor
├── assets/
│   └── lang/
│       ├── en.json                # English translations
│       ├── km.json                # Khmer translations
│       └── zh.json                # Simplified Chinese translations
├── Models/
│   ├── TaskItem.swift             # Task SwiftData model
│   ├── TaskList.swift             # Custom list SwiftData model
│   ├── SubTaskItem.swift          # Checklist subtask SwiftData model
│   ├── TaskEnums.swift            # Priority, recurrence, smart lists, sort/filter, color presets
│   └── SeedDataService.swift      # Seeding, recurring completion, duplicate, JSON export helpers
├── Theme/
│   ├── AppTheme.swift             # Auto / Light / Dark / Glass styling & responsive AppFonts
│   └── LocalizationManager.swift  # JSON loader & runtime localization helper
└── Views/
    ├── MainRootView.swift         # NavigationSplitView, sheet routing, keyboard/menu actions
    ├── SidebarView.swift          # Smart tiles, My Lists, Tags, inline theme switcher
    ├── TaskListView.swift         # Searchable, filterable, sortable task list & quick-add bar
    ├── TaskRowView.swift          # Task row card & metadata pills
    ├── TaskDetailView.swift       # Task inspector, subtasks, tags, schedule, duplicate/delete
    ├── NewTaskSheet.swift         # New task creation modal
    ├── ListEditorSheet.swift      # List creation/editor modal with color & SF Symbol picker
    └── SettingsView.swift         # Language, theme, text size, defaults, and database tools
```

---

## Requirements & Setup

- **Xcode**: 26.0 or newer (compatible with iOS / iPadOS 27.0 SDKs & simulators and macOS)
- **Minimum Deployment Targets**: iOS 26.0 / macOS 26.0 / visionOS 26.0
- **Frameworks**: `SwiftUI`, `SwiftData`, `Observation`

### Build & Run

1. Open `Task Flow.xcodeproj` in Xcode.
2. Select the **`Task Flow`** scheme.
3. Choose a run destination (for example **iPhone 18 Pro**, **iPad Pro 13-inch (M5)**, or **My Mac**).
4. Press `⌘R` to build and run.

### Updating Translations

All UI strings, default lists, and default tags live in:

- `TaskManagerApp/assets/lang/en.json`
- `TaskManagerApp/assets/lang/km.json`
- `TaskManagerApp/assets/lang/zh.json`

When adding a new translation key, add it to all three JSON files so key parity is preserved across English, Khmer, and Simplified Chinese.
