# Triage Labels

The five canonical triage roles are used verbatim as label strings: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. The `/triage` categories are `bug` and `enhancement`.

`ready-for-agent` needs a `## Acceptance criteria` section with at least one list item: the AFK loop hands an issue without one back as `ready-for-human`.

The rest of the taxonomy lives in `docs/agents/issue-tracker.md`.

## Platform and Widget labels

- `platform:ios`, `platform:android`: the app the issue changes. An issue that changes an app carries its platform beside its `area:*` label, both when it changes both. Docs-only and `.sandcastle/` issues carry neither.
- `area:widget`: the home-screen Widget, on either platform.
- `area:*` has no platform dimension: an Android Today issue is `platform:android` + `area:today`.
- These labels go on new issues only.
