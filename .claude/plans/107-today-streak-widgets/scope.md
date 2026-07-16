# Scout Report: #107 Today + streak widgets (read-only)

**Branch**: issue/107-today-streak-widgets   **Agents**: 2

## Relevant Files

### Widget extension (`DailyQuestWidget/`)
- `DailyQuestWidget/DailyQuestWidget.swift:6` — `PlaceholderEntry: TimelineEntry` (only `date`).
- `DailyQuestWidget/DailyQuestWidget.swift:10` — `DailyQuestProvider: TimelineProvider` (non-configurable); `placeholder`/`getSnapshot`/`getTimeline`.
- `DailyQuestWidget/DailyQuestWidget.swift:26` — `getTimeline` calls `try ModelContainerFactory.make()` only as an entitlement smoke-test; **reads no data yet** (scaffold #106). Logs via `Logger(subsystem: "co.kndev.DailyQuest", category: "widget")`.
- `DailyQuestWidget/DailyQuestWidget.swift:35` — `DailyQuestWidgetEntryView` already uses `@Environment(\.theme)`; static "DailyQuest" label.
- `DailyQuestWidget/DailyQuestWidget.swift:51` — `DailyQuestWidget: Widget` — `StaticConfiguration`, `kind = "DailyQuestWidget"`, families `.systemSmall, .systemMedium` only.
- `DailyQuestWidget/DailyQuestWidget.swift:64` — `@main DailyQuestWidgetBundle: WidgetBundle`.
- `DailyQuestWidget/DailyQuestWidget.entitlements:7` — App Group `group.co.kndev.DailyQuest`.

### Core — persistence / shared container
- `Packages/Core/Sources/Core/Persistence/SwiftDataHabitStore.swift:4` — `@ModelActor public actor SwiftDataHabitStore`; synthesized `init(modelContainer:)`.
- `…/SwiftDataHabitStore.swift:64` — `func fetchHabits(activeOn date: Date, calendar: Calendar = .current) throws -> [Habit]` — unarchived `LocalHabit`, filtered in Swift: `daily` always; `weekdays` → `scheduleWeekdays.contains(calendar.weekday)`.
- `…/SwiftDataHabitStore.swift:97` — `func fetchCompletions(habitId:from:to:) throws -> [HabitCompletion]`. Also `fetchActiveHabits()` :56, `insertCompletion` :83, `deleteCompletion` :89.
- `…/Persistence/AppGroup.swift:10` — `public static let identifier = "group.co.kndev.DailyQuest"`; `:17` `userDefaults` suite.
- `…/Persistence/ModelContainerFactory.swift:25` — `public static func make(inMemory: Bool = false) throws -> ModelContainer` — the shared factory both app + widget call; `groupContainer: .identifier(AppGroup.identifier)` for on-disk, in-memory stays process-local. Schema `[LocalHabit, LocalHabitCompletion]`.
- `…/Persistence/LocalHabit.swift:5` — `@Model`; `id`, `scheduleKindRaw`, `scheduleWeekdays:[Int]`, `cueHour/Minute`, `createdAt`, `archivedAt?` (nil==active), `@Relationship completions:[LocalHabitCompletion]`. `init(from:Habit)` :46, `toDomain()` :71.

### Core — domain / design system
- `…/Domain/StreakCalculator.swift:5` — `public struct StreakCalculator: Sendable`, `init()`.
- `…/Domain/StreakCalculator.swift:10` — `currentStreak(completedDays: Set<Date>, schedule: Schedule, asOf: Date, createdAt: Date, calendar: Calendar = .current) -> Int` (per-habit; unscheduled days transparent; incomplete `asOf` doesn't break). `:35` `bestStreak(...)`.
- `…/Domain/Habit.swift:3` — `Habit { id, title, identityTag?, tinyVersion?, schedule: Schedule, cueTime?, createdAt, archivedAt? }`.
- `…/Domain/Schedule.swift:3` — `enum Schedule { case daily; case weekdays(Set<Weekday>) }`.
- `…/UI/DesignSystem/DesignSystem.swift:12` — `resourceBundle = Bundle.module`.
- `…/UI/DesignSystem/DesignSystem+Theme.swift:6` — `Theme { colors; fonts; spacing; radius }`; `:34` `@Entry var theme` on `EnvironmentValues`; consume via `@Environment(\.theme)`.
- `DesignSystem+Color.swift:10` — `Colors { textPrimary, textSecondary, background, checkFill, accent, error }` via `Color("DQ…", bundle: .module)`.
- `DesignSystem+Font.swift` / `+Spacing.swift` / `+Radius.swift` — `Fonts`, `Spacing{xs…xxl}`, `Radius`.

### App — hook points + wiring
- `Features/Today/Sources/Today/Presentation/TodayViewModel.swift:23` — `func toggle(habitId: UUID) async` (optimistic → `service.toggleCompletion` → reload).
- `Features/Today/Sources/Today/Data/LocalTodayService.swift:59` — `toggleCompletion(habitId:)` persists via store. **Widget-reload hook point** (VM or service).
- `Features/HabitEditor/Sources/HabitEditor/Data/LocalHabitEditorService.swift` — `create` :27, `update` :45, `archive` :50, `delete` :55, each emits `onEvent(.created/.updated/.archived/.deleted)`. `onEvent` (`HabitEditorEvent`) wired in `DailyQuest/ViewFactory.swift:82` (`makeReminderOnEvent`). **Cleanest editor reload hook.**
- `DailyQuest/DailyQuestApp.swift:10` — `@main`; builds container via `ModelContainerFactory.make()`, wraps in `ViewFactory` :14, `.defaultAppStorage(AppGroup.userDefaults)` :23.
- `DailyQuest/RootCoordinator.swift:8` — gates on `@AppStorage(hasOnboarded)` → `MainTabView` or onboarding.
- `DailyQuest/MainTabView.swift:5` — currently renders `TodayTab` directly (single screen, no `TabView`).

### pbxproj / target config
- `DailyQuest.xcodeproj/project.pbxproj` — target `DailyQuestWidgetExtension` (`app-extension`, `.appex`), links Core (`productName = Core`), `CODE_SIGN_ENTITLEMENTS = DailyQuestWidget/DailyQuestWidget.entitlements`, `INFOPLIST_FILE = DailyQuestWidget/Info.plist`, bundle id `co.kndev.DailyQuest.DailyQuestWidget`, embedded via "Embed Foundation Extensions". App entitlements `DailyQuest/DailyQuest.entitlements` carry matching App Group.

## Patterns Observed
- Store is a `@ModelActor` **actor** → all reads are `async`; `TimelineProvider` (completion-handler API) must wrap reads in a `Task`.
- Shared cross-process store already fully plumbed (App Group + `ModelContainerFactory`); widget just needs to actually **read** it now.
- StreakCalculator is **per-habit** (Set<Date> + Schedule + createdAt), not app-global — the "current streak" the widget shows needs a defined meaning.
- No URL scheme / `onOpenURL` / `widgetURL` exists anywhere yet — deep link is greenfield. App is effectively single-screen (Today), so a deep link mostly just needs to open the app.

## Unresolved Questions (for plan/grill)
1. **What does "current streak" mean** for a single-number widget? Per-habit StreakCalculator only. Options: max across today's habits, a designated/first habit, or count of "days with all scheduled habits done". Needs a defined app-level streak.
2. Families beyond the scaffold's `.systemSmall/.systemMedium`: issue also wants `accessoryCircular` + `accessoryRectangular` (lock screen). Add to `supportedFamilies`.
3. Where to assemble the widget entry (a Core-side read/aggregation helper vs. inline in the provider) so it's testable against an in-memory container.
4. Deep link mechanism: a `dailyquest://today` scheme + `onOpenURL`, or rely on default app-open (single screen)?
5. Timeline reload cadence: next-midnight refresh entry + `WidgetCenter.reloadAllTimelines()` on completion/edit.
