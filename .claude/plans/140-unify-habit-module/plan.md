---
title: Unify HabitDetail + HabitEditor into one Habit module (sheet)
ticket: "#140"
status: completed
complexity: MEDIUM
mode: auto
blockedBy: []
blocks: []
created: 2026-07-23
---

## Overview
Merge the `HabitDetail` and `HabitEditor` SPM feature packages into ONE package renamed `Habit`.
One `@MainActor @Observable HabitViewModel` (nested `Mode`) with a single `load()` populates both
the edit draft and the progress state (streaks, weekly %, heatmap); one `HabitView` renders the
editable fields plus — in edit mode only — the stats row + 18-week heatmap. Today's chevron and
Add both open this one sheet; the read-only detail push is deleted. Behaviour-equivalent to the two
old screens combined — the polished one-list layout (Variant B) and behaviour tweaks are separate
follow-ups (out of scope).

## Acceptance Criteria (feature-level)
- [ ] AC1 — Tapping a habit opens a single sheet showing its stats + heatmap **and** editable fields; Save commits & dismisses. → Phase 2 + 3
- [ ] AC2 — Add opens the same sheet in create mode (no progress section); Save creates & dismisses. → Phase 2 + 3
- [ ] AC3 — Archive & Delete work from both the row menu and the sheet; reminders cancelled, widget refreshes. → Phase 1 (services) + 3 (wiring)
- [ ] AC4 — Editing a habit reschedules its reminder & refreshes the widget. → Phase 1 (event) + 3 (wiring)
- [ ] AC5 — `HabitDetail`/`HabitEditor` packages no longer exist; `ViewFactory`/`MainTabView` import `Habit`. → Phase 3
- [ ] AC6 — Workspace scheme (app + all packages, incl. `HabitTests`) builds & tests pass. → Phase 3 checkpoint

## Approach
**Absorb HabitEditor into HabitDetail's slot, rename the result `Habit`.** Both packages are
structurally identical (dep on `Core` only, no cross-dep), so the merge is mechanical for the moved
files; the only *new* code is the merged `HabitViewModel` + `HabitView` (union of the two old
VM/View pairs) and the rewritten VM tests. Two service protocols are kept verbatim and composed
behind the one VM:
- **`HabitDetailService`** (read, non-throwing) — the one read path: reads the habit (seeds draft +
  `loadedHabit`) **and** completions history for streaks/weekly%/heatmap.
- **`HabitEditorService`** (write, throwing, event-emitting) — write-only: all mutations
  (create/update/archive/delete + `HabitEditorEvent`). Its `fetch(id:)` is kept on the protocol
  (ticket: protocols moved unchanged) but is no longer called by the VM.

`load()` in edit mode reads the habit via `detailService.habit(id:)` (non-throwing, swallow-to-empty as
today) to seed the draft + `loadedHabit`, then `detailService.completions(...)` for history → computes
streaks/weekly%/heatmap (logic ported unchanged from `HabitDetailViewModel`). In create mode `load()`
early-returns (empty draft, no progress). `save()/archive()/delete()` port unchanged from
`HabitEditViewModel` (writes via `editorService`).

**Fail-fast ordering:** stand up the `Habit` package and prove it builds/tests GREEN *in isolation*
(validating the module-name-vs-`Core.Habit`-type hazard on the domain/data layer first) **before**
repointing the app or deleting anything. The app keeps building on the old two packages until the
final integration phase flips everything atomically.

## Phases (vertical, dependency-ordered; each ends GREEN)

### Phase 1 — Stand up `Habit` package: domain + data + moved tests (foundation)
**Goal:** New `Features/Habit` package exists with all *unchanged* moved types (both service protocols,
`HabitDraft`, `HabitValidationError`, `HabitEditorEvent`, `HeatmapDataPoint`, both `Local*Service`
impls, `HeatmapView`) and the tests that cover them. Old packages untouched → app still builds on them.
**Steps:**
1. **Create `Features/Habit/Package.swift`** (size XS) — name `Habit`, product/target `Habit`, test target
   `HabitTests`, dep `Core` (`../../Packages/Core`), `platforms: [.iOS(.v18)]`, swift-tools 6.2, `.v6`.
   Mirror `HabitEditor/Package.swift` exactly, renamed.
2. **Move Domain files unchanged** (size M) via `git mv` into `Features/Habit/Sources/Habit/Domain/`:
   `HabitDetailService.swift`, `HabitEditorService.swift`, `HabitDraft.swift`, `HabitValidationError.swift`,
   `HabitEditorEvent.swift`, `HeatmapDataPoint.swift`. No source edits (they reference `Core.Habit`
   unqualified — see Risk R1).
3. **Move Data files unchanged** (size S) → `Features/Habit/Sources/Habit/Data/`:
   `LocalHabitDetailService.swift`, `LocalHabitEditorService.swift`.
4. **Move `HeatmapView.swift` unchanged** (size XS) → `Features/Habit/Sources/Habit/Presentation/` (stays internal).
5. **Move service + draft tests** (size M) → `Features/Habit/Tests/HabitTests/`, changing only the
   `@testable import HabitDetail` / `HabitEditor` → `@testable import Habit` (line 4 each):
   `LocalHabitDetailServiceTests.swift`, `LocalHabitEditorServiceTests.swift`, `HabitDraftTests.swift`.
6. **Dedupe shared test helpers** (size S) — both service test files define top-level `day(_:)` + a UTC
   `calendar`; in one target these **redeclare** → extract to a single `HabitTestHelpers.swift` and delete
   the duplicates. (Required, not optional — see Risk R4.)
**Checkpoint:**
- [ ] `Habit` package builds on iPhone 17 sim; `HabitDraftTests` + both `Local*ServiceTests` pass.
- [ ] Old workspace still builds (app + HabitDetail + HabitEditor unchanged).
**Depends on:** none.

### Phase 2 — Merged `HabitViewModel` + `HabitView` + rewritten VM tests
**Goal:** The one VM and one View exist and are GREEN in isolation; old VMs/Views still live in the old
dirs (deleted in Phase 3).
**Steps:**
1. **Write `HabitViewModel.swift`** (size S, `Presentation/`) — `@MainActor @Observable final class`;
   nested `enum Mode: Equatable, Sendable { case create; case edit(UUID) }`;
   `init(mode:detailService:editorService:calendar:.current, now:Date.init, streakCalculator:StreakCalculator())`.
   State: `draft`, `isLoading`, `isSaving`, private `loadedHabit`, progress `currentStreak/bestStreak/
   weeklyCompletionPercent/heatmapPoints`, `weekColumns=18`. `load()` per Approach (edit:
   `detailService.habit(id:)` → seed draft + loadedHabit, then `detailService.completions(...)` →
   streaks/weekly%/heatmap; create: early-return). Port form-binding accessors + `save()/archive()/delete()`
   from `HabitEditViewModel` unchanged (writes via `editorService`); port
   `weeklyPercent`/`makeHeatmap`/date-range from `HabitDetailViewModel` unchanged.
2. **Write `HabitView.swift`** (size S, `Presentation/`) — port `HabitEditView`'s Form (fields, schedule,
   cue, archive/delete-when-editing, delete-confirm, Cancel/Save toolbar) + move in `StatTile`; add a
   progress Section (stats row + "Last 18 weeks" `HeatmapView`) rendered **only when `isEditing`**.
   `init(viewModel:onClose:)`. Merge both `#if DEBUG` preview services.
3. **Write `HabitViewModelTests.swift`** (size M, `Tests/HabitTests/`) — rewrite against the merged VM
   using both stubs (`StubHabitDetailService` + `StubHabitEditorService`, moved in). Cover: create-mode
   load no-op/empty draft/no progress; edit-mode load seeds draft **and** progress from one pass; save
   create + edit (preserves id/createdAt/archivedAt); archive/delete forwarding; validation. (Old
   `HabitDetailViewModelTests` + `HabitEditViewModelTests` assertions fold in here.)
**Checkpoint:**
- [ ] `Habit` package builds + **all** `HabitTests` pass on iPhone 17 sim.
- [ ] Old workspace still builds.
**Depends on:** Phase 1.

### Phase 3 — Repoint app, delete old packages, pbxproj surgery
**Goal:** App uses `Habit`; old packages gone; whole workspace GREEN.
**Steps:**
1. **`ViewFactory.swift`** (size S) — imports → `import Habit` (drop `HabitDetail`/`HabitEditor`);
   replace `makeHabitEditView`+`makeHabitDetailView` with
   `makeHabitView(mode: HabitViewModel.Mode, onClose:) -> some View` building both `LocalHabitDetailService`
   + `LocalHabitEditorService(onEvent: makeHabitEditorOnEvent())` over one `SwiftDataHabitStore` →
   `HabitView(viewModel: HabitViewModel(mode:detailService:editorService:), onClose:)`. Keep
   `archiveHabit(id:)`/`deleteHabit(id:)`/`makeHabitEditorOnEvent()` (retargeted to `Habit`, logic unchanged).
2. **`MainTabView.swift`** (size S) — `import HabitEditor` → `import Habit`; delete `selectedHabitId`
   state + the `.navigationDestination(item:$selectedHabitId){ makeHabitDetailView }`; rename
   `EditorRoute`→`HabitRoute` (wraps `HabitViewModel.Mode`); repoint chevron `onSelectHabit` →
   `route = HabitRoute(mode: .edit(id))`; drop `onEditHabit`; Add → `.create`; keep
   `.sheet(item:$route, onDismiss:{ load() }){ makeHabitView(mode:onClose:) }` unconditional; archive/delete
   closures unchanged.
3. **`TodayView.swift`** (size S) — remove the `Edit` context-menu button + its `onEdit` closure param;
   keep chevron→`onSelect` (now opens edit sheet), Archive, Delete; trailing glyph stays `chevron.right`.
4. **pbxproj surgery** (size XS, one file — see Appendix A for exact edits) — reuse the `HabitEditor` ref
   cluster renamed to `Habit` (`productName`/`relativePath = Features/Habit`); delete all 5 `HabitDetail`
   entries. Net: one `Habit` local package + product dependency.
5. **Delete old dirs** (size XS) — `git rm -r Features/HabitDetail Features/HabitEditor`.
**Checkpoint:**
- [ ] Workspace scheme (app + all packages incl. `HabitTests`) builds & tests pass on iPhone 17 sim (AC6).
- [ ] `grep -rn 'HabitDetail\|HabitEditor' --include=*.swift .` and in `project.pbxproj` → no hits.
- [ ] Manual (simulator): tap habit → sheet shows stats+heatmap+fields, Save dismisses (AC1); Add → create,
      no progress, Save creates (AC2); Archive/Delete from row menu **and** sheet (AC3); edit a habit →
      reminder rescheduled + widget refreshed (AC4).
**Depends on:** Phase 2.

## File Changes (Summary Table)
| File | Module | Type | Change | Owner |
|---|---|---|---|---|
| `Features/Habit/Package.swift` | Habit | new | Package manifest (renamed from HabitEditor) | - |
| `Features/Habit/Sources/Habit/Domain/{HabitDetailService,HabitEditorService,HabitDraft,HabitValidationError,HabitEditorEvent,HeatmapDataPoint}.swift` | Habit | move | `git mv`, unchanged | - |
| `Features/Habit/Sources/Habit/Data/{LocalHabitDetailService,LocalHabitEditorService}.swift` | Habit | move | `git mv`, unchanged | - |
| `Features/Habit/Sources/Habit/Presentation/HeatmapView.swift` | Habit | move | `git mv`, unchanged (internal) | - |
| `Features/Habit/Sources/Habit/Presentation/HabitViewModel.swift` | Habit | new | Merged VM (Mode + single load) | - |
| `Features/Habit/Sources/Habit/Presentation/HabitView.swift` | Habit | new | Merged View (fields + edit-only stats/heatmap) | - |
| `Features/Habit/Tests/HabitTests/{HabitDraftTests,LocalHabitDetailServiceTests,LocalHabitEditorServiceTests}.swift` | Habit | move | `@testable import Habit`; dedupe helpers | - |
| `Features/Habit/Tests/HabitTests/HabitTestHelpers.swift` | Habit | new | Shared `day(_:)`/`calendar` (de-duped) | - |
| `Features/Habit/Tests/HabitTests/HabitViewModelTests.swift` | Habit | new | Rewritten VM tests (both stubs) | - |
| `DailyQuest/ViewFactory.swift` | app | edit | `import Habit`; `makeHabitView`; retarget archive/delete | - |
| `DailyQuest/MainTabView.swift` | app | edit | `import Habit`; drop detail push; `HabitRoute`; chevron→edit sheet | - |
| `Features/Today/Sources/Today/Presentation/TodayView.swift` | Today | edit | drop `Edit` menu item + `onEdit` param | - |
| `DailyQuest.xcodeproj/project.pbxproj` | app | edit | 2 package refs → 1 `Habit` (Appendix A) | - |
| `Features/HabitDetail/**`, `Features/HabitEditor/**` | — | delete | `git rm -r` | - |

Owner `-` = **solo run** (see Risks R2 — the work is inherently sequential: package must exist before the
app repoints, and the single `project.pbxproj` edit can't be parallelised without conflicts).

## Feature Flag
n/a (`feature_flags: none`).

## Testing Strategy
- **Framework:** Swift Testing (`import Testing`, `@Suite`/`@Test`/`#expect`/`#require`) — matches existing suites.
- **Unit (VM):** `HabitViewModelTests` against `StubHabitDetailService` + `StubHabitEditorService` — merged
  `load()` (both draft & progress from one pass in edit; empty/no-progress in create), save create/edit
  field-preservation, archive/delete forwarding, validation. Folds in both old VM suites' coverage.
- **Integration (services):** both `Local*ServiceTests` moved unchanged, run against real in-memory
  `SwiftDataHabitStore` (`ModelContainerFactory.make(inMemory: true)`); `HabitDraftTests` moved unchanged.
- **No snapshot/UI-test infra in repo** → View verified manually per Phase-3 checkpoint. No accessibility
  ids (`accessibility_ids: none`).
- **Run command (note):** the profile's `verify_command` targets `iPhone 16`, which is stale on this
  machine — run on **`iPhone 17`** simulator. Per-package (Phase 1/2): the merged package has no shared
  scheme yet (neither old one did) — use the auto-generated `Habit` scheme, or run the workspace scheme
  filtered to `HabitTests`. Final (Phase 3): workspace scheme `DailyQuest`, app + all packages, iPhone 17.

## Risks & Mitigations
| Risk | Likelihood | Mitigation |
|---|---|---|
| **R1** — Module named `Habit` collides with `Core.Habit` type → "ambiguous for type lookup" in moved files (`-> Habit?`) | Med | Fail-fast: Phase 1 builds the package first. Module names don't declare a type, so unqualified `Habit` should resolve to `Core.Habit`; if any site is ambiguous, qualify `Core.Habit` (mechanical). Verified before any app change. |
| **R2** — pbxproj corruption from manual surgery | Med | Exact edits pre-derived in Appendix A (reuse HabitEditor UUIDs, delete HabitDetail's 5 entries); build immediately after; keep the diff reviewable. |
| **R3** — Behaviour drift merging two `load()`s (double-fetch, lost re-entrancy guard, progress shown in create) | Med | Single `isLoading` guard; edit-only progress; port `weeklyPercent`/`makeHeatmap` verbatim; VM tests assert create=no-progress & edit=both. |
| **R4** — Duplicate top-level test helpers (`day`/`calendar`) redeclare in one target | High | Phase 1 step 6 extracts `HabitTestHelpers.swift`; delete per-file copies. |
| **R5** — Stale references left (`HabitDetail`/`HabitEditor` strings) break build | Low | Phase-3 checkpoint greps `.swift` + pbxproj for zero hits. |
| **R6** — Reminder/widget side-effects regress (event wiring) | Low | `makeHabitEditorOnEvent()` + `HabitEditorEvent` unchanged; `LocalHabitEditorServiceTests` assert event emission; manual AC3/AC4 check. |

## Out of Scope (separate follow-ups)
- Variant B polished one-list layout (fields + progress interwoven) — this slice stays simple/stacked.
- The two behaviour tweaks referenced by the spec.
- Any change to `TodayViewModel`, `Core`, reminder scheduler, or widget internals.

## Decisions (resolved at grill — see grill.md)
1. **VM read path** — `load(edit)` reads the habit via **`detailService.habit(id:)`** (+ `detailService.completions`);
   `editorService` is write-only, its `fetch(id:)` kept-but-unused by the VM. (Flipped from the draft's
   editor.fetch to match the ticket's read/write split.)
2. **Execution mode** — **solo** (single package + single `project.pbxproj`; parallel devs would conflict → BLOCKED).
3. **Progress placement** — top of the Form, edit-only (trivial; Variant B follow-up supersedes).
4. **R1 module name** — proceed with `Habit`; Phase-1 build verifies; qualify `Core.Habit` only if the
   compiler flags ambiguity.
5. **Package scheme** — verify via the workspace scheme on **iPhone 17** (profile's iPhone 16 is stale);
   no committed per-package `Habit` scheme required.

---

## Appendix A — `project.pbxproj` exact surgery
Reuse the **HabitEditor** cluster, rename → `Habit`; **delete** the HabitDetail cluster.

**Rename (HabitEditor → Habit), keep UUIDs `…A010` / `…30003` / `…40003`:**
- L18 PBXBuildFile comment `HabitEditor in Frameworks` → `Habit in Frameworks`.
- L73 Frameworks phase entry comment → `Habit in Frameworks`.
- L154 packageProductDependencies comment `/* HabitEditor */` → `/* Habit */`.
- L214 packageReferences comment → `XCLocalSwiftPackageReference "Features/Habit"`.
- L239-241 XCLocalSwiftPackageReference: comment → `Features/Habit`, `relativePath = Features/HabitEditor` → `Features/Habit`.
- L266-268 XCSwiftPackageProductDependency: comment → `Habit`, `productName = HabitEditor` → `Habit`.

**Delete all HabitDetail entries (UUIDs `…A011` / `…30004` / `…40004`):**
- L19 PBXBuildFile `…A011 /* HabitDetail in Frameworks */`.
- L74 Frameworks phase entry `…A011`.
- L155 packageProductDependencies `…30004 /* HabitDetail */`.
- L215 packageReferences `…40004 /* … HabitDetail */`.
- L243-246 XCLocalSwiftPackageReference HabitDetail def block.
- L270-272 XCSwiftPackageProductDependency HabitDetail def block.

(Line numbers are from the current `project.pbxproj`; match by UUID/comment, not absolute line, when editing.)
