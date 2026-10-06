# Recommended Android stack for a local-only Compose app

Research for [#209](https://github.com/knn90/DailyQuest/issues/209), part of map [#206](https://github.com/knn90/DailyQuest/issues/206). Versions checked on 2026-10-06 against the sources cited inline. No convention for research notes existed in this repo, so this file starts `docs/research/`.

Scope: persistence, dependency injection, navigation, state holders and layers, concurrency, build setup, testing. The Widget and Reminder mechanisms have their own tickets.

## Answer in one table

| Concern | Pick | Stable version | Nearest iOS analogue here | Why |
|---|---|---|---|---|
| Persistence (Tasks, Completions) | Room 3 (`androidx.room3`), KSP, bundled SQLite driver | Room 3.0.3, `sqlite-bundled` 2.7.1 | SwiftData behind `SwiftDataChecklistItemStore` | The official Room guide now teaches Room 3; it is coroutine-only, which matches the `async` store. |
| Persistence (flags) | Preferences DataStore | 1.2.1 | `UserDefaultsPreferencesStore` / `@AppStorage` | Google's replacement for SharedPreferences; exposes a `Flow`. |
| Dependency injection | Hilt, via KSP | Hilt 2.60.1, `androidx.hilt` 1.4.0 | `ViewFactory` | "Use Hilt" is the one DI library Google recommends; manual DI is the fallback. |
| Navigation | Navigation 3 | 1.2.0 (`lifecycle-viewmodel-navigation3` 2.11.0) | `RootCoordinator` + `MainTabView` owning routes, views taking closures | Compose-native, you own the back stack as a list; Navigation 2 is in maintenance mode. |
| State holders | `ViewModel` exposing one `StateFlow<UiState>`, collected with `collectAsStateWithLifecycle()` | Lifecycle 2.11.0 | `@MainActor @Observable` view models | "Strongly recommended" by Google's architecture page. |
| Layers | UI + data layers, with the optional domain layer kept | n/a | `Domain/` `Data/` `Presentation/` per feature | iOS already has a Domain; keeping it lets the Swift Domain tests act as the oracle. |
| Concurrency | Kotlin coroutines + Flow | kotlinx.coroutines 1.11.0 | Swift 6 `async`/`await`, actors, `.task {}` | "Strongly recommended"; Room, DataStore and ViewModel are all built on it. |
| Build | Gradle Kotlin DSL, version catalog, AGP built-in Kotlin, KSP, small `build-logic` | AGP 9.4.1, Gradle 9.8.0 (AGP needs 9.6.0+), Kotlin 2.4.20, KSP 2.3.12, Compose BOM 2026.09.00 | `Package.swift` per module + the Xcode workspace | One file of versions; shared module config written once. |
| Testing | JUnit 4 + `kotlinx-coroutines-test` + Turbine on the JVM; Robolectric for Compose UI tests; instrumented tests kept minimal | JUnit 4.13.2, coroutines-test 1.11.0, Turbine 1.2.1, Robolectric 4.17, `ui-test-junit4` 1.12.1 (from the BOM) | Swift Testing suites with `makeSUT`, role-named doubles, in-memory `ModelContainer` | Fast JVM tests with fakes are what Google asks for first; they need no emulator. |

Everything below explains each row and its trade-offs.

## How the versions were checked

- AndroidX libraries: the AndroidX versions table, last updated 2026-09-23 ([developer.android.com/jetpack/androidx/versions](https://developer.android.com/jetpack/androidx/versions)), cross-checked against Google Maven metadata (`dl.google.com/dl/android/maven2/.../maven-metadata.xml`).
- Compose: BOM mapping page ([developer.android.com/develop/ui/compose/bom/bom-mapping](https://developer.android.com/develop/ui/compose/bom/bom-mapping)). BOM 2026.09.00 maps to Compose UI/Foundation/Runtime 1.12.1 and Material 3 1.4.0.
- AGP: release notes ([developer.android.com/build/releases/gradle-plugin](https://developer.android.com/build/releases/gradle-plugin)) describe 9.4.0 (September 2026); Google Maven lists 9.4.1 as the newest non-preview build.
- Gradle: `https://services.gradle.org/versions/current` returns 9.8.0 (built 2026-09-24).
- Kotlin: [kotlinlang.org/docs/releases.html](https://kotlinlang.org/docs/releases.html) lists 2.4.20 (2026-09-07) as the latest stable; 2.5.0 is due December 2026.
- Hilt, KSP, coroutines, Turbine, Robolectric, JUnit: Maven Central metadata (`repo1.maven.org/maven2/.../maven-metadata.xml`), plus [dagger.dev/hilt/gradle-setup](https://dagger.dev/hilt/gradle-setup) for Hilt.

Not verified, and worth confirming when the first Android issue is built:

- That Gradle 9.8.0 works with AGP 9.4.1. The AGP notes only state a minimum of 9.6.0. Safe default: use the Gradle version the Android Studio new-project wizard writes into the wrapper.
- That Kotlin 2.4.20 and KSP 2.3.12 are a tested pair with AGP 9.4.1. AGP 9 bundles Kotlin Gradle plugin 2.2.10 as a floor and lets you raise it ([AGP 9.0 release notes](https://developer.android.com/build/releases/agp-9-0-0-release-notes)).
- The exact wiring of the Compose compiler plugin (`org.jetbrains.kotlin.plugin.compose`) under AGP's built-in Kotlin. Google's built-in Kotlin page does not mention it; Now in Android still declares a `compose` plugin in its catalog.

Now in Android (Google's reference sample) lags these numbers in places: on 2026-10-06 its catalog had AGP 9.3.2, Kotlin 2.3.0, Hilt 2.59, Room 2.8.3 and Navigation 3 1.0.0 ([libs.versions.toml](https://github.com/android/nowinandroid/blob/main/gradle/libs.versions.toml)). Treat it as a guide to shape, not to version numbers.

## Persistence

**Pick: Room 3 for Tasks and Completions, Preferences DataStore for the onboarding flag.**

Room is Google's wrapper over SQLite: you write Kotlin data classes (`@Entity`), an interface of queries (`@Dao`), and Room generates the code at build time. Google's guide says "We recommend using Room instead of using the SQLite APIs directly" and its setup block now uses `androidx.room3:room3-runtime:3.0.3` with `ksp("androidx.room3:room3-compiler:3.0.3")` ([Save data in a local database using Room](https://developer.android.com/training/data-storage/room), updated 2026-09-09).

Room 3 versus Room 2, from the [Room 3 release notes](https://developer.android.com/jetpack/androidx/releases/room3):

- New package and Maven group (`androidx.room3`), so tutorials written for `androidx.room` need their imports adjusted.
- KSP only, Kotlin code generation only.
- DAO functions must be `suspend` or return a `Flow`. That is the same shape as the iOS store's `async throws` methods.
- A `SQLiteDriver` is required to build the database. The bundled driver (`androidx.sqlite:sqlite-bundled`, stable 2.7.1) ships its own SQLite, so behaviour is the same on every Android version back to min SDK 26.
- Room 2 (`androidx.room` 2.8.5) still exists and most blog posts and Now in Android still use it. Starting a new app on it means a migration later.

Trade-off in plain terms: Room 3 has less community material than Room 2, and agents may write Room 2 imports from habit. The first Android issue should pin the `androidx.room3` coordinates in the version catalog so a wrong import fails to compile.

How it maps from iOS:

| iOS | Android |
|---|---|
| `@Model` classes `LocalChecklistItem`, `LocalChecklistItemCompletion` | `@Entity` data classes, kept inside the data module |
| `SwiftDataChecklistItemStore` (`@ModelActor`) returning `Sendable` domain structs | A store class over a `@Dao`, returning domain `data class`es; Room moves queries off the main thread itself |
| `.cascade` delete rule on completions | `@ForeignKey(onDelete = CASCADE)` |
| `toggleCompletion` as one actor-isolated step | One `@Transaction` DAO function, or `withWriteTransaction { }` |
| `ModelContainerFactory.make(inMemory: true)` | `Room.inMemoryDatabaseBuilder(...)` |
| "Wipe the store before release" migration note | `fallbackToDestructiveMigration` pre-release; exported schema JSON + `Migration`s after |
| `#Predicate` unreliable on stored arrays, so filtering happens in Swift | SQL handles it, but weekday sets need a `TypeConverter` or a join table (schema ticket) |

Alternatives considered:

- SQLDelight: you write SQL, it generates Kotlin. Solid, but not a Google library and aimed at multiplatform, which is out of scope.
- DataStore alone: fine for a handful of flags, wrong for queryable Tasks and Completions.
- Realm: MongoDB ended development of the Realm SDKs; not a candidate.

Preferences DataStore replaces `UserDefaultsPreferencesStore`. Google's page says "If you're using SharedPreferences to store data, consider migrating to DataStore instead" and warns "Never create more than one instance of DataStore for a given file in the same process" ([DataStore](https://developer.android.com/topic/libraries/architecture/datastore), updated 2026-09-09). So the DataStore instance must be a singleton provided by DI. The iOS App Group has no direct counterpart here; whether the Widget needs one is the Widget ticket's question.

## Dependency injection

**Pick: Hilt 2.60.1, with its compiler run through KSP.**

Google's architecture recommendations list "Use dependency injection" as strongly recommended and "Use Hilt" as recommended ([Recommendations for Android architecture](https://developer.android.com/topic/architecture/recommendations), updated 2026-10-05). The DI overview calls Hilt "Jetpack's recommended library for dependency injection in Android" ([Dependency injection in Android](https://developer.android.com/training/dependency-injection)). Neither page mentions Koin. Google's Hilt page shows the KSP setup and the Compose pattern: constructor-inject a `@HiltViewModel`, then call `hiltViewModel()` in the composable ([Dependency injection with Hilt](https://developer.android.com/training/dependency-injection/hilt-android), updated 2026-10-01; its snippet still says 2.57.1, Maven Central and dagger.dev have 2.60.1).

What Hilt is, in iOS terms: `ViewFactory` written by a code generator. You annotate constructors with `@Inject` and write small `@Module` classes that say "when someone asks for `TodayService`, give them `LocalTodayService`". Hilt checks the whole graph at build time and wires it.

| iOS | Android with Hilt |
|---|---|
| `ViewFactory` as the only composition root | `@HiltAndroidApp` application class + `@Module`s in the app module |
| `makeTodayViewModel()` | `@HiltViewModel class TodayViewModel @Inject constructor(service: TodayService)` + `hiltViewModel()` |
| `private let modelContainer` shared by every `make…` | `@Singleton @Provides` database and DataStore |
| `OnboardingReminders` private adapter struct | `@Binds` an adapter class in the app module to the Onboarding-declared interface |
| `ViewFactory.preview` | Previews take plain state, not a ViewModel, so they need no DI |
| Stubs passed into `init` in tests | Same: call the constructor directly in JVM tests; Hilt is not involved |

Trade-offs:

- Hilt (pick): build-time safety, the path every Google doc and codelab assumes, handles ViewModel lifetimes for you. Costs: annotations to learn, generated code, slower builds, and `@Inject` in feature code.
- Manual DI: an `AppContainer` class that is a literal port of `ViewFactory`. Easiest to read for someone coming from this codebase, no library. Costs: you write ViewModel factories by hand, and Google's samples will not match your code. A reasonable fallback if Hilt gets in the way; Google's page describes it as a learning step rather than the recommendation.
- Koin: popular, simple Kotlin DSL, but resolves at runtime (a missing binding crashes when the screen opens) and is not what Google documents.

One wrinkle for the module shape: if Domain modules are plain Kotlin (no Android), their classes can still use `javax.inject.Inject`, or stay annotation-free and be provided from `@Provides` functions in the app module. The second keeps Domain as clean as the Swift one.

For `hiltViewModel()` the `androidx.hilt` group (stable 1.4.0) publishes both `hilt-navigation-compose` and `hilt-lifecycle-viewmodel-compose`; Now in Android depends on the second, which does not pull in Navigation 2.

## Navigation

**Pick: Navigation 3 (`androidx.navigation3`) 1.2.0.**

Navigation 3 is Google's newer Compose-only navigation library. The back stack is an ordinary list you own; each entry is a `@Serializable` key; a `NavDisplay` composable shows the top entry. Google says it "improves upon the original Jetpack Navigation API" by giving "a simpler integration with Compose" and "full control of the back stack" ([Navigation 3](https://developer.android.com/guide/navigation/navigation-3), updated 2026-09-14).

Evidence it is the forward path:

- The Navigation 2 release page carries a caution that the library "is in maintenance mode and will only receive critical fixes; new features are not planned" ([Navigation releases](https://developer.android.com/jetpack/androidx/releases/navigation)).
- Navigation 3 went stable in November 2025 ([Jetpack Navigation 3 is stable](https://android-developers.googleblog.com/2025/11/jetpack-navigation-3-is-stable.html)), and Now in Android has moved to it.
- Deep links, which the Widget and Reminders need, are in the stable API as of 1.2.0 (`DeepLinkRequest`, `UriDeepLinkMatcher`, `BackStackMatcher` for building a synthetic back stack) ([Navigation 3 releases](https://developer.android.com/jetpack/androidx/releases/navigation3)).

Evidence against, stated honestly: the general navigation overview still says "If your app is built entirely with Jetpack Compose, use Navigation Compose" ([Navigation](https://developer.android.com/guide/navigation), updated 2026-09-23), and neither page says outright "new apps should use Navigation 3". Google's docs are mid-transition. Navigation 2 (2.10.2) would work and has far more tutorials; it is the fallback if Navigation 3 blocks something.

Why it fits this codebase: iOS navigation is closures plus a coordinator that owns routes. Navigation 3 is the same idea.

| iOS | Android with Navigation 3 |
|---|---|
| `RootCoordinator` switching Onboarding / main on `hasOnboarded` | Root composable choosing the start key from the DataStore flag |
| `MainTabView` owning routes and presenting them | A `NavDisplay` with an `entryProvider` in the app module |
| Views take `onAddChecklistItem`, `onSelectChecklistItem`, `onClose` | Screen composables take the same lambdas; only the app module touches the back stack |
| `ChecklistItemViewModel.Mode` passed to `makeChecklistItemView` | A `@Serializable data class` key carrying the Task id and mode |
| `WidgetDeepLink` | A `DeepLinkMatcher` mapping a URI or `Intent` to a key |

Things to know:

- Requires compileSdk 37 (min SDK 23, so min SDK 26 is fine) and the kotlinx.serialization plugin (library stable 1.11.0).
- ViewModels are scoped to a back stack entry by adding `rememberViewModelStoreNavEntryDecorator()` from `androidx.lifecycle:lifecycle-viewmodel-navigation3` (2.11.0) ([Save and manage navigation state](https://developer.android.com/guide/navigation/navigation-3/save-state)). That page does not show `hiltViewModel()`; Now in Android is the working reference for Hilt + Navigation 3.
- The migration guide lists what its recipes do not cover: more than one level of nested navigation, shared destinations, custom destination types. DailyQuest needs none of these.

## State holders and architecture layers

**Pick: a `ViewModel` per screen exposing one immutable `UiState` as a `StateFlow`; keep Domain / Data / Presentation.**

From Google's recommendations page: strongly recommended are a clearly defined data layer and UI layer, unidirectional data flow, AAC ViewModels at screen level, lifecycle-aware collection (`collectAsStateWithLifecycle()`), a single-activity app, and "Do not send events from the ViewModel to the UI". A domain layer is "Recommended in big apps" and described elsewhere as "an optional layer that sits between the UI layer and the data layer" ([Domain layer](https://developer.android.com/topic/architecture/domain-layer)).

DailyQuest keeps the Domain layer anyway, for two reasons specific to this port: the Swift Domain suites are the behavioural oracle, and streak and schedule math should be plain Kotlin with no Android imports so it tests on the JVM in milliseconds.

| iOS | Android |
|---|---|
| `@MainActor @Observable final class TodayViewModel` with `private(set) var` state | `class TodayViewModel : ViewModel()` with `val uiState: StateFlow<TodayUiState>` |
| Several observed properties plus computed ones (`showsFullEmptyState`, `markedCount`) | One `data class TodayUiState`; derived values as computed properties on it, so they stay unit-testable |
| `@State private var viewModel` in the screen | `hiltViewModel()` at the screen's entry composable only |
| Subview handed `let viewModel` | Child composables get plain state and lambdas. Google: "Don't pass ViewModel instances down to other composable functions" ([State holders](https://developer.android.com/topic/architecture/ui-layer/stateholders)) |
| `.task { await viewModel.load() }` | `init { viewModelScope.launch { … } }`, or better, a `Flow` from Room turned into state with `stateIn` |
| `TodayService` protocol in `Domain/`, `LocalTodayService` in `Data/` | `interface TodayService` in domain, `LocalTodayService` in data. Google calls this role a repository; the name can stay `Service` to match the glossary and the Swift code |
| View model returns a `Bool` or sets state on failure | Same; errors become fields of `UiState` |

Two behaviours differ from iOS and matter for the port:

- A `ViewModel` survives rotation and other configuration changes; an `@State`-held Swift view model has no such event to survive. State that must also survive the OS killing the process goes through `SavedStateHandle` or the database.
- Room can return `Flow<List<…>>` that re-emits when the table changes. iOS reloads by calling `todaysSnapshot()` again after a toggle. On Android the ViewModel can observe instead, which removes the manual reload. Whether to keep the optimistic toggle is a slice-level decision.

Material 3 itself (`androidx.compose.material3` 1.4.0) comes from the Compose BOM; its look is the prototype ticket's subject.

## Concurrency

**Pick: Kotlin coroutines and Flow (kotlinx.coroutines 1.11.0).**

"Use coroutines and flows" is strongly recommended at both the layer and the ViewModel level on Google's recommendations page.

| Swift 6 here | Kotlin |
|---|---|
| `async` / `async throws` function | `suspend fun` (exceptions are unchecked; no `throws` in the signature) |
| `Task { }` in a view action | `viewModelScope.launch { }` in the ViewModel |
| `.task { }` for view-lifetime work | `LaunchedEffect` in a composable; `viewModelScope` for screen-lifetime work |
| `@MainActor` | `Dispatchers.Main`; `viewModelScope` uses it by default |
| `actor` / `@ModelActor` isolating SwiftData | Room runs suspend DAO calls on its own executor; a `Mutex` covers anything else |
| `Sendable` checking | No compiler equivalent. Immutable `data class`es and `val`s do the job by convention |
| `AsyncSequence` / Observation | `Flow`, `StateFlow` |
| `now: () -> Date`, `calendar: Calendar` injected | Inject `java.time.Clock` and `ZoneId`; `java.time` is built in from API 26, so no desugaring is needed |

Rules Google states that the port should adopt: suspend functions are main-safe (the callee switches dispatcher, not the caller), and dispatchers are injected rather than hard-coded so tests can swap them ([Domain layer](https://developer.android.com/topic/architecture/domain-layer), [Testing Kotlin flows](https://developer.android.com/kotlin/flow/test)).

The iOS rule "unstructured concurrency lives at the edges" carries over directly: `launch` only in ViewModels and the app module, `suspend` everywhere else.

## Build setup

**Pick: Gradle with Kotlin DSL build files, one version catalog, AGP's built-in Kotlin, KSP, and a small `build-logic` included build.**

Plain-terms glossary:

- Gradle is the build tool (the role `xcodebuild` + SwiftPM play). The Android Gradle Plugin (AGP) teaches it to build Android apps.
- A module is a folder with a `build.gradle.kts`, the counterpart of an SPM package with its `Package.swift`.
- The version catalog is one file, `gradle/libs.versions.toml`, listing every library and plugin version. Google: version catalogs "enable you to add and maintain dependencies and plugins in a scalable way" ([Migrate your build to version catalogs](https://developer.android.com/build/migrate-to-catalogs)). Android Studio's templates use one.
- KSP runs code generators (Room, Hilt) at build time. It replaces the older kapt. AGP 9's built-in Kotlin is incompatible with the `kotlin-kapt` plugin, and Google says "If you use kapt, we recommend that you migrate your project to KSP" ([Migrate to built-in Kotlin](https://developer.android.com/build/migrate-to-built-in-kotlin), updated 2026-09-15). Room 3 is KSP-only regardless.
- Built-in Kotlin: since AGP 9.0 "you no longer have to apply the `org.jetbrains.kotlin.android` plugin". Older tutorials that add it are out of date.
- Convention plugins are small plugins you write once in a `build-logic/` folder, so each module's build file is a few lines instead of a copy of the same Android settings. Now in Android does this "without the pitfalls of the `buildSrc` directory" ([build-logic README](https://github.com/android/nowinandroid/blob/main/build-logic/README.md)).

Recommendation on convention plugins: yes, but few. With `app`, `core` and four features, split by layer or not, there will be six or more near-identical build files. Three plugins cover it: Android library, Android library with Compose, plain Kotlin (JVM) library for Domain code. Now in Android has sixteen; do not copy that. If this feels heavy on day one, starting with plain per-module build files and extracting plugins later is a small refactor.

Toolchain to pin:

| Piece | Version | Note |
|---|---|---|
| AGP | 9.4.1 | Needs Gradle 9.6.0+, JDK 17, Build Tools 36.0.0; supports up to API 37 |
| Gradle | 9.8.0 current | See the unverified list above |
| Kotlin | 2.4.20 | Raised above AGP's bundled 2.2.10 floor |
| KSP | 2.3.12 | KSP2; its version no longer embeds the Kotlin version |
| Compose BOM | 2026.09.00 | A BOM sets every Compose library version from one number |
| compileSdk / targetSdk | 37 | Navigation 3 1.2.0 requires compileSdk 37 |
| minSdk | 26 | Given |
| kotlinx.serialization | 1.11.0 | For Navigation 3 keys |
| AndroidX Core / Activity | 1.19.1 / 1.13.0 | `activity-compose` hosts the single activity |

Analogue: `Package.swift` per feature with "each feature depends on Core alone" becomes Gradle modules with `implementation(project(":core"))`, and the dependency rule can be enforced the same way, by what each module declares. `public` versus internal maps to Kotlin's default `public` versus `internal`, where `internal` means "this Gradle module only".

## Testing

**Pick: JVM tests first (JUnit 4, `kotlinx-coroutines-test`, Turbine, hand-written fakes); Robolectric to run Compose UI tests on the JVM; a thin layer of instrumented tests, if any.**

Google's strongly recommended testing items are "Prefer fakes to mocks" and "Test StateFlows", with unit tests for ViewModels and for the data layer as the minimum ([recommendations](https://developer.android.com/topic/architecture/recommendations)). The strategy page says "Most apps should have many small tests and relatively few big tests" and to pick "the lowest layer of the pyramid that can give the team the right level of feedback" ([Testing strategies](https://developer.android.com/training/testing/fundamentals/strategies), updated 2026-09-01).

| Tool | Version | Role | iOS analogue |
|---|---|---|---|
| JUnit 4 | 4.13.2 | Test runner. Android's own test rules (`createComposeRule`, the Robolectric runner) are JUnit 4 | Swift Testing `@Suite` / `@Test` |
| `kotlin.test` or JUnit asserts | with Kotlin 2.4.20 | Assertions | `#expect`, `#require` |
| `kotlinx-coroutines-test` | 1.11.0 | `runTest` runs suspend code with virtual time; `Dispatchers.setMain` for ViewModels | `@MainActor` async tests |
| Turbine | 1.2.1 | Reads a `Flow` item by item (`awaitItem()`). Google's flow-testing page shows it as a "convenient API" ([Testing Kotlin flows](https://developer.android.com/kotlin/flow/test)) | Awaiting observed state changes |
| Robolectric | 4.17 | Fakes the Android framework on the JVM, so tests needing a `Context` or Compose UI run without an emulator | Running package tests without booting the app |
| Compose UI test | `ui-test-junit4` 1.12.1 via BOM | `composeTestRule.onNodeWithText("…").performClick()` | Mostly none here; iOS tests view models, not views |
| Room in-memory database | Room 3.0.3 | Real store under the `Local…Service` tests | `ModelContainerFactory.make(inMemory: true)` |

Notes on each:

- JUnit 4 versus JUnit 5/6 (Jupiter 6.1.3 exists): Android's tooling targets JUnit 4. Jupiter needs a third-party Gradle plugin for Android modules. Use JUnit 4 everywhere for one mental model. Backtick function names (``fun `completing a due Task extends its Streak`()``) give the sentence-style names that `@Test("…")` gives in Swift.
- Turbine matters only where a test must see a sequence of emissions. For `StateFlow`, Google's advice is to assert on `.value`. Expect Turbine in a minority of tests.
- Robolectric: Google says to use it "for isolated UI behavior tests for components, feature or application tests", and for non-UI unit tests "only … as a last resort" ([Robolectric strategies](https://developer.android.com/training/testing/local-tests/robolectric)). So: Domain and ViewModel tests are plain JVM; Robolectric only where Compose or a `Context` is involved.
- Instrumented tests (on an emulator or device) are still required for "system UI like edge-to-edge" and similar. They are slow and need an emulator in the Sandbox, which is the open "how Kotlin tests run in the loop" item on the map.
- Hilt has test support (`@HiltAndroidTest`), needed only for instrumented or Robolectric tests that start real screens. JVM tests call constructors directly, as the Swift suites do.
- Screenshot tests (Compose Preview Screenshot Testing, or Roborazzi as Now in Android uses) are optional and left out of the baseline.

The Swift test conventions port one for one: `sut` and `makeSUT(...)`, arrange / act / assert, `Stub…` / `Spy…` / `Fake…` private classes in the test file, a fixed `Clock` in UTC for deterministic time, view models against stubbed services and `Local…Service` against a real in-memory database.

Two open points for the test-gating decision:

- Room 3 with the bundled driver is a Kotlin Multiplatform library with a JVM target, so store tests may run as plain JVM tests with no Robolectric at all. Not verified here; worth a ten-minute spike because it decides whether the Data layer needs Robolectric.
- Robolectric 4.17's release notes say JDK 21 is needed when running against SDK 36 or later, while AGP 9.4 requires only JDK 17. The Sandbox image should carry JDK 21. Confirm against [the Robolectric release notes](https://github.com/robolectric/robolectric/releases) when setting it up.

## Questions this research surfaced

1. Navigation 3 versus Navigation 2: Google's docs disagree with each other today. This note picks Navigation 3; the map's navigation and deep-link item should confirm it once the Widget and Reminder entry points are known.
2. Module granularity: one Gradle module per feature with Domain/Data/Presentation as packages, or one module per layer per feature. This decides whether Domain can be a plain Kotlin (JVM) module and how many build files exist.
3. Whether Hilt annotations may appear in Domain code, or Domain stays annotation-free and is wired from the app module.
4. Date and time types in the schema: `java.time` (`Instant`, `LocalDate`, `LocalTime`, `DayOfWeek`) and how each is stored in SQLite. Belongs to the persistence schema item.
5. Observe-or-reload: whether Today observes a Room `Flow` or mirrors the iOS reload-after-toggle with an optimistic update.
6. Whether Data-layer tests can run on the plain JVM with the bundled SQLite driver, and the JDK the Sandbox needs. Belongs to the test-gating item.
