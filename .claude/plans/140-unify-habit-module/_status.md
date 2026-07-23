# Status — Unify HabitDetail + HabitEditor into one Habit module

- **Ticket:** [#140](https://github.com/knn90/DailyQuest/issues/140)
- **Base:** main
- **Branch:** issue/140-unify-habit-module
- **Type:** feat

## Phase checklist
- [x] 1. Resolve input (issue #140 fetched)
- [x] 2. Init branch + status
- [x] 3. Scout → scope.md
- [x] 4. Plan → plan.md
- [x] 4.5 Grill → hardened plan
- [x] GATE: approval
- [x] 5. Implement (ios-execute, solo) — Habit package + merged VM/View + app rewire + pbxproj
- [x] Verify — Habit 60 tests + Today tests pass (iPhone 17); app builds. Workspace `test` action unconfigured on main (pre-existing) → per-package.
- [x] Review — ios-code-review: fixes applied (VM @State ownership, chevron a11y, VM test hardening). No Critical/Important open.
- [x] 6. Commit (granular, [#140])
- [ ] 7. PR → main
- [ ] 8. Ticket transition (n/a — GitHub issue; PR references #140)
- [ ] 9. Report

## Pending manual QA (blocked on host)
- Live-simulator smoke needs `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` (user's password). Manual AC1–AC4 checklist in the PR body.
