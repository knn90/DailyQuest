# DailyQuest

## Project docs

- `docs/agents/coding-standards.md`: architecture, concurrency, UI and test rules; how to verify a change.
- `docs/agents/git-conventions.md`: branches, commits, PRs.
- `PRODUCT.md` (what and for whom), `DESIGN.md` (visual system).

## Agent skills

### Issue tracker

GitHub Issues on `knn90/DailyQuest`, via the `gh` CLI. Requires `gh auth switch --user knn90` first — the default `gh` account cannot see this repo. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles plus `bug` / `enhancement`, using their default label strings. See `docs/agents/triage-labels.md`.

### Domain docs

Multi-context: `CONTEXT-MAP.md` → DailyQuest (`CONTEXT.md`, `docs/adr/`) and AFK Loop (`.sandcastle/CONTEXT.md`, `.sandcastle/docs/adr/`). See `docs/agents/domain.md`.
