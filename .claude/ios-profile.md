---
# ios-profile.md — single source of project-specific facts for the ios-* skill suite.
# Every ios-* skill reads this FIRST.

app_name:                 DailyQuest
state: existing           # existing | greenfield

# ── Repo layout ────────────────────────────────────────────────
project_file:             DailyQuest.xcworkspace
source_roots: [DailyQuest/, Features/*/Sources, Packages/*/Sources]
test_roots: [Features/*/Tests, Packages/*/Tests]
generated_paths: [*.pbxproj]
docs_root:                none
plans_dir:                .claude/plans
reports_dir:              .claude/reports
rules_file:               none

# ── Architecture ───────────────────────────────────────────────
architecture:             MVVM-C
state_type:               "@Observable"            # Observation framework; ViewModels are @MainActor @Observable
di:                       manual-init              # constructor injection wired through ViewFactory
navigation:               Coordinator/Flow         # RootCoordinator + OnboardingFlowView + MainTabView
ui_framework:             SwiftUI
min_ios:                  26

# ── Integrations (set to `none` if unused — skills skip the related checks) ──
networking:               none                     # local-only app
localization:             none
accessibility_ids:        none
feature_flags:            none
crash_reporting:          none
ticket_system:            GitHub
ticket_pattern:           '#\d+'                   # branches: issue/<n>-...  · commits: [#<n>]
ticket_fetch:             gh                       # gh issue view <n>

# ── Workflow / PR (used by ios-resolve + ios-execute --team) ───
default_base_branch: main
pr_tool:                  gh

# ── Verification ───────────────────────────────────────────────
verify_command: |
  xcodebuild test -workspace DailyQuest.xcworkspace -scheme DailyQuest -destination 'platform=iOS Simulator,name=iPhone 16'

# ── Rigor ──────────────────────────────────────────────────────
high_rigor_domains: []     # none — local habit tracker, no payments/auth/network/PII

# ── Specialist skills (optional add-ons) ───────────────────────
specialists:               # unset = auto-use all installed ios-*-expert skills
---

# Project Notes (free text)

- **Modular layout.** App shell lives in `DailyQuest/`; feature modules in `Features/<Name>/`
  (e.g. `Today`, `HabitEditor`); shared code (models, design system, SwiftData store) in
  `Packages/Core/`. Each module is its own SPM package with a matching `*Tests` target.
- **Persistence is SwiftData.** `Core` owns the `@Model` types, `ModelContainer`, and
  `SwiftDataHabitStore`. Features depend on protocol services (e.g. `TodayService`,
  `HabitEditorService`) and never touch SwiftData directly — DI happens in `ViewFactory`.
- **Swift 6 language mode**, `swift-tools-version: 6.2`, all packages `platforms: [.iOS(.v26)]`.
  Expect strict concurrency: ViewModels are `@MainActor`, services are `Sendable`.
- **Layering convention** inside a feature: `Domain/` (protocols + models) and
  `Presentation/` (ViewModel + View). New features should follow the same split.
- **Tests use Swift Testing** alongside XCTest where present; keep new tests in the module's
  `*Tests` target. `verify_command` runs the workspace scheme (app + all packages).
