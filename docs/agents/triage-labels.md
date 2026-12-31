# Triage Labels

The five canonical triage roles are used verbatim as label strings: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. The `/triage` categories are `bug` and `enhancement`.

`ready-for-agent` needs a `## Acceptance criteria` section with at least one list item: the AFK loop hands an issue without one back as `ready-for-human`.

## Factory labels

`labels/create-labels.ts` in `.github/factory/` creates them.

- Triggers: `agent:implement` on an issue builds it into a draft PR. `agent:explore`, `agent:review`, `agent:implement-spec`: later Factory workflows.
- State: `agent:in-progress` (building), `agent:blocked` (refused, failed or cancelled; reason in a comment), `agent:queued` (starts when its last blocker closes).
- A Factory run takes `ready-for-agent` off; the label alone starts nothing.

The rest of the taxonomy lives in `docs/agents/issue-tracker.md`.

## Platform and Widget labels

- `platform:ios`, `platform:android`: the app the issue changes. An issue that changes an app carries its platform beside its `area:*` label, both when it changes both. Docs-only and `.sandcastle/` issues carry neither.
- `area:widget`: the home-screen Widget, on either platform.
- `area:*` has no platform dimension: an Android Today issue is `platform:android` + `area:today`.
- These labels go on new issues only.
