# Triage Labels

The five canonical triage roles are used verbatim as label strings: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. The `/triage` categories are `bug` and `enhancement`.

Platform and Widget labels are below; the rest of the taxonomy lives in `docs/agents/issue-tracker.md`.

## Platform and Widget labels

- `platform:ios`, `platform:android`: the app the issue changes. An issue that changes an app carries its platform beside its `area:*` label, both when it changes both. Docs-only and `.sandcastle/` issues carry neither.
- `area:widget`: the home-screen Widget, on either platform.
- `area:*` has no platform dimension: an Android Today issue is `platform:android` + `area:today`.
- Issues opened before these labels existed are not relabelled.
