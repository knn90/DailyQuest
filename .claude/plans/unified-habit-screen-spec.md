# Unified Habit Screen — Specification

> **Status:** Ready for `/ios-plan`.
> **Source map:** [Map: merge the habit detail and edit screens into one](https://github.com/knn90/DailyQuest/issues/127).
> This spec is the destination of that wayfinding map; every decision below traces to a closed ticket, linked inline. Where this spec and a ticket disagree, the ticket's resolution comment wins — but they should not disagree.

## 1. Goal

Merge the two habit screens — the read-only **HabitDetail** (heatmap + streaks) and the **HabitEditor** sheet (editable fields, archive, delete) — into a **single unified habit screen** that shows progress *and* lets you edit, in one view. The same screen also serves habit **creation**. When this is built, `HabitDetail` and `HabitEditor` cease to exist as separate feature modules.

This document is the spec, not the plan. It fixes *what* the screen is and *how it is wired*; `/ios-plan` decides the phasing and the edit sequence.

## 2. Presentation & editing model

Decided in [Editing interaction model for the unified habit screen](https://github.com/knn90/DailyQuest/issues/129) (reversed from an earlier push+autosave answer) and grounded by the research in [How should a pushed, editable detail screen commit its changes?](https://github.com/knn90/DailyQuest/issues/128).

- The unified screen is a **modal sheet**, not a pushed screen. It keeps the current `HabitEditView` shape: its own `NavigationStack`, **Cancel** top-left (`.cancellationAction`), **Save** top-right (`.confirmationAction`).
- **Commit semantics stay explicit — there is no autosave.** Edits live in a `HabitDraft` buffer and commit **only** on Save. Cancel discards.
  - This closed [When does an autosaved edit actually commit?](https://github.com/knn90/DailyQuest/issues/137) as moot and dissolved most of [What does autosave do with invalid and destructive field states?](https://github.com/knn90/DailyQuest/issues/136): there is no autosave path to guard.
- **Discard confirmation:** because it is a sheet, `interactiveDismissDisabled` is available and *is* used to intercept an interactive dismiss when the draft has unsaved changes, offering a discard confirmation. (On a pushed screen this was impossible — iOS 26 has no API to intercept a `NavigationStack` pop; that impossibility is what drove the sheet decision.)
- **Accepted tradeoff:** a habit has **no pushed destination** of its own. Nothing can navigate deeper *from* the habit screen. Deeper per-habit navigation (history, notes, sub-screens) is **out of scope** and foreclosed by this decision — see §9.

### Save validity & errors

From [What does autosave do with invalid and destructive field states?](https://github.com/knn90/DailyQuest/issues/136):

- **Save is disabled while `!draft.isValid`** (empty title, over-length title, `weekdays([])`). An invalid state can never reach a write — same as today's `HabitEditView`.
- **Add inline errors on the offending field** so a disabled Save button says *why* (e.g. an empty-title message on the title field, an empty-schedule message on the weekday picker). `draft.validationErrors` already provides the per-field `HabitValidationError` cases; the view maps them to the fields. This is the one net-new behaviour over today's editor.
- Because Save is gated on `isValid`, **`HabitValidationError` is unreachable at the service boundary.** A throw from validation is a programmer error, not a user-facing state; do not rely on the current silent `return false`.
- The **`Every day` toggle** restores the **prior weekday selection for the session only** — held on the view model, never persisted. Toggling off `Every day` and back on must not lose the weekdays the user had picked.

## 3. Screen layout

Decided in [Prototype the unified habit screen layout](https://github.com/knn90/DailyQuest/issues/134) — **Variant B, "one list"** (prototype on branch `prototype/unified-habit-layout`).

- **One continuous grouped `List`** (replaces today's `Form` in `HabitEditView`), top to bottom:
  1. **Progress section** (edit mode only): the stats row (Current streak / Best streak / Last 7 days) followed by the **`Last 18 weeks` heatmap**. The heatmap is a **full-bleed row inside the list** — row insets zeroed (`.listRowInsets(EdgeInsets())`) — so it is not cramped by default cell padding. This dissolves the "chart bolted onto a settings page" tension.
  2. **Habit** — title, identity tag.
  3. **2-minute version** — tiny version.
  4. **Schedule** — `Every day` toggle + weekday picker.
  5. **Reminder** — remind-me toggle + time picker.
  6. **Archive / Delete** (edit mode only) — see §5.
- **Sheet ergonomics** entailed by the layout: **large detent** with **internal scroll**; the `NavigationStack` **stays** (it earns its place by hosting the Cancel/Save toolbar).
- **The `HeatmapView` itself is reused as-is** — not redesigned (out of scope, §9). Stats tiles and the `Last 18 weeks` caption carry over from `HabitDetailView`.

## 4. Create flow

Decided in [Does creating a habit use the same screen?](https://github.com/knn90/DailyQuest/issues/131).

- **Same screen, same view.** Create reuses the unified sheet.
- The **Progress section is omitted in create mode** — a new habit has no history, so the heatmap/stats half is simply not rendered. This reuses the existing `isEditing` gate (the same gate that already hides archive/delete in create mode).
- **Save dismisses the sheet, unchanged.** No morph-from-create-into-stats; the created habit's screen is not re-shown. (Consistent with the Today-refresh path, §6.)
- **`Mode` survives** as the single `.create` / `.edit(UUID)` switch that drives every mode difference (Progress section, archive/delete section, nav title, create-vs-update on Save). Its naming and module home are settled by §5's merge.

## 5. Module, view-model & service architecture

Decided in [How do HabitDetail and HabitEditor become one module?](https://github.com/knn90/DailyQuest/issues/132), amended by [Where do archive and delete live?](https://github.com/knn90/DailyQuest/issues/133).

### Module

- **`HabitDetail` absorbs `HabitEditor` into one SPM module, renamed `Habit`.** Both old feature packages (`Features/HabitDetail`, `Features/HabitEditor`) are **deleted**.
- Follows the project's per-feature `Domain/` + `Presentation/` (+ `Data/`) split (see `.claude/ios-profile.md`).

### View & view model

- One view: **`HabitView`** (merges `HabitDetailView` + `HabitEditView`).
- One fresh `@MainActor @Observable` view model: **`HabitViewModel`**. **Both old view models are deleted** (`HabitDetailViewModel`, `HabitEditViewModel`) and their behaviour is re-implemented on the merged VM — this is a rewrite, not a mechanical splice, because the two VMs currently overlap (both load a habit) and must share one load.
- **`Mode`** (`.create` / `.edit(UUID)`) **nests on `HabitViewModel`** (as it nests on `HabitEditViewModel` today).
- The VM composes both concerns:
  - **Read/progress state** — title, identity tag, current/best streak, weekly percent, heatmap points — loaded in edit mode only (matches `HabitDetailViewModel.load()`, including the `StreakCalculator`, 18-week window, and full-history fetch for streaks predating the window).
  - **Edit/draft state** — the `HabitDraft` buffer, form bindings, validity, inline errors, Save/Archive/Delete actions (matches `HabitEditViewModel`).
- On open in edit mode, **one load** populates both halves. (`HabitViewModel.load()` must fetch the habit once and drive both the draft *and* the progress view, not issue two independent fetches.)

### Services — two protocols kept

Decision [#132](https://github.com/knn90/DailyQuest/issues/132) explicitly keeps **two** service protocols rather than merging them:

- **`HabitDetailService`** — read, non-throwing: `habit(id:)`, `completions(forHabitId:from:to:)`.
- **`HabitEditorService`** — write, throwing, event-emitting: `fetch`, `create`, `update`, `archive`, `delete`.
- Both are **relocated into `Habit`** and **composed behind the one `HabitViewModel`** (a merged VM holding both). Their local implementations `LocalHabitDetailService` / `LocalHabitEditorService` relocate with them; each still wraps `Core`'s `SwiftDataHabitStore`.
- `HabitDraft`, `HabitValidationError`, `HabitEditorEvent`, `HeatmapDataPoint` move into `Habit` unchanged (names preserved — see side effects, §7).

## 6. Today-row interaction & refresh

### Row behaviour — decided in [What happens to the Today row's tap targets and context menu?](https://github.com/knn90/DailyQuest/issues/130), amended by [#139](https://github.com/knn90/DailyQuest/issues/139).

- **The row does not move.** Row body still toggles completion; the trailing chevron button still opens the habit.
- **The chevron now presents the unified *sheet*** (edit mode) instead of pushing the read-only detail. The `onSelectHabit` → `navigationDestination(item:)` → `HabitDetailView` push path is **removed**; `onSelectHabit` and `onEditHabit` collapse into one route that presents the sheet in `.edit(habit.id)` mode.
- **Trailing glyph stays `chevron.right`.** Decision [#139](https://github.com/knn90/DailyQuest/issues/139): no glyph swap. `info.circle` was recommended and **declined** in favour of the familiar affordance. Accepted tradeoff: `›` connotes push while the target is now a sheet. *(This reverses [#130](https://github.com/knn90/DailyQuest/issues/130)'s note that the glyph "must change".)*
- **Context menu keeps Archive / Delete; `Edit` is removed** as a duplicate route (the chevron already opens the editable screen). Currently `TodayView` row has `Button("Edit", …, action: onEdit)` at `TodayView.swift:152` — that button and the `onEditHabit` closure it calls are deleted.
- **Swipe actions are ruled out**: `.swipeActions` is `List`-only and Today is a `ScrollView`/`LazyVStack`.

### Refresh — decided in [How does Today refresh once the editor sheet is gone?](https://github.com/knn90/DailyQuest/issues/138).

- **Unchanged from today.** Because the unified screen is a sheet, Today keeps its existing `.sheet(onDismiss:) { await viewModel.load() }` refresh path in `TodayTab` (`DailyQuest/MainTabView.swift`).
- The reload stays **unconditional** — archive/delete can commit from *inside* the sheet, so dismiss-reason cannot gate it.
- **Live refresh of the *open* sheet is out of scope** (§9): the sheet holds a snapshot from open to dismiss.

## 7. Archive & delete

Decided in [Where do archive and delete live?](https://github.com/knn90/DailyQuest/issues/133).

- **Both homes.** Archive/Delete live **on the Today row long-press context menu** (per §6) **and** at the bottom of the unified sheet (edit-only section, as `HabitEditView` has them today).
- **Only Delete confirms.** Archive is direct (no dialog). Delete shows a `.confirmationDialog` in **both** places.
- **Only the delete *copy* is shared:** the confirmation title + message move to a **`Core` constant** that both the `Habit` module and `Today` reference. Each site keeps its **own** `.confirmationDialog` — a shared view-modifier was rejected as too heavy.
- **Two commit paths, two refresh paths:**
  - **Sheet** archive/delete → the action **dismisses the sheet** (it is modal, §2) → Today reloads unconditionally on dismiss (§6).
  - **Row** (no-sheet) archive/delete → acts with no sheet open, then `TodayViewModel.load()` refreshes directly (the current `onArchiveHabit` / `onDeleteHabit` closures in `TodayTab`).

## 8. Side-effect path (reminders + widget) & `ViewFactory` surface

### Event path — unchanged, decided across [#132](https://github.com/knn90/DailyQuest/issues/132) and [#138](https://github.com/knn90/DailyQuest/issues/138).

- **`HabitEditorEvent` keeps its name and its callback path intact.** `create`/`update`/`archive`/`delete` on `HabitEditorService` (now in `Habit`) still emit `.created` / `.updated` / `.archived` / `.deleted`.
- `ViewFactory.makeHabitEditorOnEvent()` is unchanged: each event reloads all widget timelines (`WidgetCenter.shared.reloadAllTimelines()`) and routes to `ReminderScheduler` (schedule on create/update, cancel on archive/delete). Best-effort, off-main, self-healing via `syncRemindersOnLaunch()` — as documented on that method today.
- Save emits `.updated`; **sheet** archive/delete now emit `.archived` / `.deleted` **from within the sheet** (they used to fire from the same editor, so the event still originates there); **row** archive/delete emit via the `ViewFactory.archiveHabit(id:)` / `deleteHabit(id:)` service calls (which also carry the `onEvent` callback).

### `ViewFactory` surface — decided in [#132](https://github.com/knn90/DailyQuest/issues/132), **amended by [#133](https://github.com/knn90/DailyQuest/issues/133).**

- `makeHabitEditView(mode:onClose:)` and `makeHabitDetailView(habitId:)` **collapse into a single `makeHabitView(mode:onClose:)`** that builds `HabitView` + `HabitViewModel` with both services composed. (The detail factory disappears because there is no standalone detail screen.)
- **`archiveHabit(id:)` and `deleteHabit(id:)` survive** on `ViewFactory` (amendment from [#133](https://github.com/knn90/DailyQuest/issues/133), overriding [#132](https://github.com/knn90/DailyQuest/issues/132)'s "collapse to only `makeHabitView`"). They are **retargeted** at the merged `Habit` module's `HabitEditorService` and serve the Today row's **no-sheet** archive/delete path.
- Imports in `ViewFactory` and `MainTabView` move from `HabitDetail` + `HabitEditor` to **`Habit`**.

## 9. Out of scope

Carried from the map's Out-of-scope section; the spec ends at the boundaries below.

- **Implementing the unified screen.** This spec is the deliverable; the build is `/ios-plan` → `/ios-execute`.
- **Redesigning `HeatmapView`.** Reused as-is.
- **`MainTabView` / second-tab work.**
- **Deeper navigation from a habit** (history, notes, per-habit sub-screens). Foreclosed by the sheet decision ([#129](https://github.com/knn90/DailyQuest/issues/129)); revisiting means redrawing the destination.
- **Live self-refresh of the open unified sheet.** The sheet holds a snapshot open→dismiss; it does not observe the store mid-session. The only external writer (the widget completion App Intent, `HabitCompletionToggler`) can't run while the app's sheet is foregrounded, and a stale cell self-corrects on next open. (Decided while resolving [#138](https://github.com/knn90/DailyQuest/issues/138).)

## 10. Notes for `/ios-plan` (deferred, not yet specified)

These were left in the map's **Not yet specified** section — real work, but below spec resolution. Flag them for the plan to size; they are not open decisions.

- **Test migration.** The two feature test targets merge into one `HabitTests` under `Habit`: `HabitViewModelTests` rewritten against the fresh merged VM; `LocalHabitDetailServiceTests` + `LocalHabitEditorServiceTests` relocated (both service protocols survive, so both suites survive). `HabitDraftTests` relocates unchanged.
- **Empty / sparse states.** A habit created today shows an all-blank heatmap above the fields on its first edit-mode open. Confirm the Progress section reads acceptably when history is near-empty.
- **Keyboard behaviour.** Whether the stats row + heatmap stay on screen while a text field is focused in the large-detent sheet, or scroll away. Decide during layout implementation.

## Appendix — current-state file anchors (for the plan)

| Concern | Today |
| --- | --- |
| Editor view / VM | `Features/HabitEditor/Sources/HabitEditor/Presentation/HabitEditView.swift`, `HabitEditViewModel.swift` |
| Detail view / VM | `Features/HabitDetail/Sources/HabitDetail/Presentation/HabitDetailView.swift`, `HabitDetailViewModel.swift`, `HeatmapView.swift` |
| Draft / validation | `Features/HabitEditor/.../Domain/HabitDraft.swift`, `HabitValidationError.swift` |
| Services | `HabitEditorService.swift` + `LocalHabitEditorService.swift`; `HabitDetailService.swift` + `LocalHabitDetailService.swift` |
| Event | `Features/HabitEditor/.../Domain/HabitEditorEvent.swift` |
| Wiring | `DailyQuest/ViewFactory.swift` (`makeHabitEditView`, `makeHabitDetailView`, `archiveHabit`, `deleteHabit`, `makeHabitEditorOnEvent`), `DailyQuest/MainTabView.swift` (`TodayTab`) |
| Today row | `Features/Today/Sources/Today/Presentation/TodayView.swift` (context menu ~`:151`, chevron ~`:132`) |
