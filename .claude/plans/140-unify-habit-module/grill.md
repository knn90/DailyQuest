# Grill: Unify HabitDetail + HabitEditor into one Habit module

**Plan**: .claude/plans/140-unify-habit-module/plan.md   **Ticket**: #140   **Date**: 2026-07-23   **Branch**: issue/140-unify-habit-module

## Decisions
| # | Decision | Recommended | Chosen | Plan change |
|---|---|---|---|---|
| 1 | Which service reads the habit in `load(edit)`? | Detail service reads (habit + completions); editor write-only | **Detail service reads** | Approach + Phase 2 step 1 rewritten: `detailService.habit(id:)` seeds draft+loadedHabit; `editorService.fetch(id:)` kept-but-unused |
| 2 | Solo vs team execution (MEDIUM complexity) | Solo | **Solo** | Owners already `-`; resolve will call `ios-execute --solo` |

## Answered by the codebase / ticket (not asked)
- **R1 module-name vs `Core.Habit` collision** — build-verifiable, not a design choice; module names don't declare a type, so unqualified `Habit` resolves to `Core.Habit`. Phase-1 checkpoint proves it; mechanical `Core.Habit` qualify if the compiler complains. (`Packages/Core/Sources/Core/Domain/Habit.swift`)
- **Progress section placement** — ticket says layout stays "simple/stacked; Variant B is a follow-up" → trivial, auto-decided top/edit-only.
- **Old VM test files deleted vs moved** — ticket: "VM tests rewritten against the merged VM" → rewrite into `HabitViewModelTests`, folding both old suites' coverage.
- **iOS deployment target / tools version** — both source packages + siblings use `iOS(.v18)`, swift-tools 6.2, `.v6` (`Features/HabitEditor/Package.swift`) → merged package matches.
- **Package scheme for per-package testing** — neither old package had a shared scheme; workspace scheme (app + all packages incl. HabitTests) on **iPhone 17** covers `HabitTests`. Profile's `iPhone 16` destination is stale.

## Assumptions surfaced (now explicit)
- Keeping **two** protocols means one read method is unused-by-VM regardless of choice; with decision #1 it's `HabitEditorService.fetch(id:)` — retained on the protocol (ticket: "protocols kept") and still exercised by `LocalHabitEditorServiceTests`.
- `detailService.habit(id:)` is non-throwing (swallow-to-nil); `save(edit)` preserves id/createdAt/archivedAt from the resulting `loadedHabit` — behaviour-identical to the old `editorService.fetch` + `try?` path for existing habits.
- Merged test target puts two files' top-level `day(_:)`/`calendar` helpers in one module → **redeclaration**; Phase-1 step 6 de-dupes into `HabitTestHelpers.swift` (Risk R4, High).

## Still open (owner)
- None. All decisions resolved; remaining risks (R1 collision, R2 pbxproj) are verified at build checkpoints during execution, not pre-decisions.
