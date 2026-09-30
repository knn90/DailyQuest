# Git Conventions

Every change starts from a GitHub issue on `knn90/DailyQuest` and lands on `main` through a PR.

## Branches

`issue/<n>-<slug>`, cut from `main`, one issue per branch.

- `<n>`: the issue number.
- `<slug>`: 2–5 lowercase, hyphenated words from the issue title.

Example: `issue/165-day-progress-bar`.

Older history also has `feat/`, `chore/` and `claude/` prefixes. Don't create new ones.

## Commits

```
[#<n>] - Imperative summary
```

- Imperative mood, sentence case, no trailing period, under ~72 characters: `[#165] - Show the day's progress on Today as a segmented bar`.
- Describe the behaviour or intent, not the files touched.
- One logical change per commit. Tests go in the same commit as the code they cover.
- Add a body only when the *why* isn't obvious from the summary.

## Pull requests

- Base: `main`. Title: same format as a commit, `[#<n>] - Imperative summary`.
- Body opens with `Closes #<n>.` so merging closes the issue; one `Closes` line per issue when a PR covers several.
- Then a short *what & why*, notable decisions, and how it was verified (tests run, simulator checks).
- Only the maintainer merges. Merge commits are kept; don't squash or rebase shared branches.
- Never force-push `main`, and never commit directly to it.
