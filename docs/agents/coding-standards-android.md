# Android Coding Standards

The rules Android code in this repo follows. Reviewers check changes against this doc.

## Stack

Use the platform's first-party library where one exists: Google (Jetpack/AndroidX), JetBrains for the Kotlin language libraries, or the OS itself. A third-party library needs a stated reason; the exceptions so far are in the table.

| Concern | Library | Made by |
|---|---|---|
| UI | Jetpack Compose + Material 3 | Google |
| Database | Room 3 (`androidx.room3`, KSP, bundled SQLite driver) | Google |
| Flags | Preferences DataStore | Google |
| Screen state | one `ViewModel` per screen exposing one `StateFlow<UiState>` | Google + JetBrains |
| Navigation | Navigation 3 | Google |
| Dependency injection | Hilt, via KSP | Google |
| Concurrency | coroutines + Flow | JetBrains |
| Navigation keys | kotlinx.serialization | JetBrains |
| Widget | Jetpack Glance | Google |
| Reminders | one-shot `AlarmManager` alarm per Task | OS |
| Dates | `java.time` | OS |
| Build | Gradle Kotlin DSL, version catalog, AGP 9 built-in Kotlin, KSP, a small `build-logic` | Gradle + Google |
| Tests | JUnit 4, `kotlinx-coroutines-test`, hand-written fakes, Compose `ui-test` | community / JetBrains / Google |
| Compose UI tests without an emulator | Robolectric: third-party, kept because no emulator runs in the loop's Sandbox | community |
| Typeface | Nunito, bundled: third-party open licence, kept because Google ships no rounded face | community |

- Every version lives in `android/gradle/libs.versions.toml`; no build file names one.
- Compile and target SDK 37, min SDK 26, JDK 17. Application ID `co.kndev.dailyquest`.
- AGP 9 has Kotlin built in: no `org.jetbrains.kotlin.android` plugin, no `kotlin {}` block, no `android.useAndroidX`, no kapt.
- Room is `androidx.room3`, never `androidx.room`. Its converter annotations are `@ColumnTypeConverter` / `@ColumnTypeConverters`.
- JUnit 4, not 5: Android's own test rules and the Robolectric runner target it.
- No Turbine and no mocking library.

## Module layout

`android/` is the Gradle root. Modules mirror the iOS packages:

```
android/
├── app/            composition root, navigation host, debug seed   (= ios/DailyQuest/)
├── widget/         Glance Widget, depends on core                  (= ios/DailyQuestWidget/)
├── core/           Domain, persistence, design system              (= ios/Packages/Core)
├── features/
│   └── today/  checklistitem/  onboarding/  reminders/             (= ios/Features/*)
└── build-logic/    convention plugins: Android library, Android library with Compose, plain Kotlin
```

- One Gradle module per feature, each depending on `core` alone.
- Inside a feature module, three packages:
  - `domain`: the module's interfaces and models.
  - `data`: `core`-backed implementations (`Local…Service`) and Android-framework adapters.
  - `presentation`: composables, ViewModels, formatters (only in modules with UI).
- No Android imports in `domain`. It is a rule, not a module boundary.
- Anything used only inside its module is `internal` or `private`.

## Coroutines and time

- `suspend` functions and `Flow` everywhere; a `suspend` function is safe to call from the main thread.
- `launch` only in ViewModels (`viewModelScope`) and in `app`. Dispatchers are injected, never hard-coded.
- Domain models are immutable `data class`es or enums with `val` properties.
- Time is an input: inject `java.time.Clock` and `ZoneId`. No `LocalDate.now()`, `Instant.now()` or `ZoneId.systemDefault()` outside `app` and `widget`, the two entry points.
- A day is a `LocalDate`; created and archived moments are `Instant`; a Cue time is a `LocalTime`.
- `Weekday` is our own enum, named as in Swift, mapped to `DayOfWeek`.
- A Completion keeps the day the person saw when they tapped; it is never re-bucketed after a time-zone change.
- The Heatmap's first day of the week comes from the device locale and is injected.

## ViewModels, navigation and dependency injection

- One `ViewModel` per screen, exposing one immutable `UiState` as a `StateFlow`. Derived values are computed properties on the `UiState`.
- The screen's entry composable gets its ViewModel with `hiltViewModel()` and collects with `collectAsStateWithLifecycle()`. Every composable below it takes plain state and lambdas, never a ViewModel.
- The ViewModel sends no events to the UI; anything the UI must react to is a field of `UiState`.
- Today observes the database: Room pushes a new list when data changes. No reload after a toggle, no optimistic update. This is the one intended shape difference from the iOS view models.
- Navigation is lambdas: screens take `onAddChecklistItem`, `onSelectChecklistItem`, `onClose` and similar. The keys (`Onboarding`, `Today`, `ChecklistItem(id?)`) and the navigation host live in `app`; only `app` touches the back stack.
- Hilt annotations appear only on ViewModels (`@HiltViewModel`) and in `app`. `domain` and `data` are plain Kotlin with constructor injection, wired from `app`, the single composition root.
- When one feature needs another's capability, the feature declares an interface and `app` binds an adapter to it.
- DataStore has one instance per file, provided as a singleton from `app`.

## Persistence

- Room stays inside `RoomChecklistItemStore`. `@Entity` classes (`LocalChecklistItem`, `LocalChecklistItemCompletion`) stay inside it; the store returns domain `data class`es.
- A Completion's primary key is (Task id, day), with a cascade-delete foreign key to the Task. A Completion has no id of its own.
- Toggling a Completion is one `@Transaction`: insert if absent, else delete.
- Days and Cue times are stored as ISO text (`2024-01-15`, `07:30`), moments as epoch milliseconds, a Schedule's weekdays as day names in one text column (`MONDAY,WEDNESDAY`).
- `hasOnboarded` lives in DataStore, not Room.
- Android Auto Backup stays on for the database and DataStore.
- `DebugSeed` lives in `app`'s debug source set and inserts its Task once, in debug builds only.
- **Migrations, pre-release:** the database is version 1 and a schema change wipes it (`fallbackToDestructiveMigration`). The schema JSON is exported (`ksp { arg("room.schemaLocation", "$projectDir/schemas") }`) and committed with every schema change. **Real migrations are required before the first Play release**; from then on a schema change without one is a bug.

## Errors

- ViewModels catch failures and turn them into `UiState` fields.
- Validation errors are state shown beside the field, in the iOS wording.

## UI

Follow `android/DESIGN.md`. In short:

- Every colour, text style and shape comes from the theme; no literal colour or fixed size at a call site.
- Text sizes are in `sp`, so the system font scale applies.
- Surfaces the app draws are flat: no elevation.
- Touch targets are at least 48×48 dp.
- Interactive rows merge their semantics for TalkBack; icon-only buttons get a content description.
- Icons are Material Symbols.
- Each screen has a `@Preview` for every screen state iOS has a preview for, in light and dark, fed by fake services.

## Naming and style

- Code names match Swift: `ChecklistItem` for Task, `details` for Description, `StreakCalculator`, `TodayService`, `LocalTodayService`, and so on.
- An interface in `domain` and its implementation in `data` keep the Swift names (`…Service`, `Local…Service`), not `…Repository`.
- Code explains itself; a KDoc comment on public API says *why* when the code can't.

## Tests

The iOS suites are the oracle: Android behaviour is proven by porting them case for case.

- Test-first per slice: write the Kotlin tests the issue names before the code.
- A Kotlin test name equals the Swift `@Test("…")` title verbatim, as a backtick function name; the suite file name matches the Swift one. A dropped or adapted case needs a stated reason in the PR.
- No new cases beyond the oracle, except where iOS has nothing to port: Room mapping, alarm scheduling and Reminder next-occurrence maths get their own tests, named in the issue.
- JUnit 4 with `kotlinx-coroutines-test` (`runTest`). Assert on `StateFlow.value`.
- The subject is `sut`, built by a `makeSUT(...)` helper.
- Arrange / act / assert, separated by blank lines.
- Test doubles are hand-written `private class`es in the test file that uses them, named by role: `Stub…`, `Spy…`, `Fake…`.
- Test behaviour through each type's API: ViewModels against stubbed services, `Local…Service` against a real in-memory database (`Room.inMemoryDatabaseBuilder` with `BundledSQLiteDriver`).
- Domain, service, ViewModel and store tests run on the plain JVM, without Robolectric. Store tests need `sqlite-bundled-jvm` as a test dependency.
- Robolectric is for Compose UI tests only, pinned to SDK 35 in `robolectric.properties` (SDK 37 needs Java 21). Use the v2 `createComposeRule`.
- No instrumented tests. Previews are not tested.
- Deterministic time: a fixed `Clock` in UTC; `day(n)` is `LocalDate.of(2024, 1, 1).plusDays(n)`, a Monday.

## Verifying a change

Run the unit tests, the debug build and Lint:

```bash
cd android && ./gradlew testDebugUnitTest assembleDebug lintDebug
```
