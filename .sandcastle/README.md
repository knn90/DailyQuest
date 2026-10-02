# Sandcastle

Tooling for the AFK loop (#169). Vocabulary: [`CONTEXT.md`](CONTEXT.md). Decisions: [`docs/adr/`](docs/adr/).

Node lives here only; the repo root has no `package.json`.

## Setup

Needs Node 22+ and Docker Desktop running.

```bash
npm --prefix .sandcastle ci
npm --prefix .sandcastle run build-image
cp .sandcastle/.env.example .sandcastle/.env
cp .sandcastle/host.env.example .sandcastle/host.env
```

Fill both from the comments in each file. `.env` is the container's env (Sandcastle injects every key in it); `host.env` stays on the host.

Rebuild the image after changing `Dockerfile`.

## Smoke run

From the repo root:

```bash
npx --prefix .sandcastle tsx .sandcastle/smoke.ts
```

Passes when the host reads an issue with `GH_TOKEN`, the container has no GitHub token, and an Opus agent in the container reads the repo and lists its mattpocock-skills.

## AFK loop

From the repo root:

```bash
npx --prefix .sandcastle tsx .sandcastle/afk.ts [--cap 5]
```

Works Revision PRs, then Eligible issues, one at a time, up to the cap. An Eligible issue: an Opus Implementer in Docker on `issue/<n>-<slug>`, then a Host test run (every package under `Packages/` and `Features/`, then the app build, iPhone 17 simulator) on the worktree. Failures go back to the Implementer. Once green, an Opus Reviewer in the same container runs the code-review skill against the issue and `docs/agents/coding-standards.md` (as on `main`), then reviews its design with the codebase-design skill, commits its fixes, and the host re-tests; failures go back to the Reviewer, which then fixes only those. Both agents share the Attempt budget. The reviewed, green branch is pushed as a `ready-for-human` PR naming the Reviewer's logs, where findings it declined are explained.

- A Reviewer with no new commits skips the re-test: that commit is already green.
- Diff guard: after every agent run, a branch touching a package manifest (`Package.swift`, `Package@swift-*.swift`), `Package.resolved`, Xcode project/scheme/config files, `.swiftpm/`, scripts, `.github/` or `.sandcastle/` is handed off untested.
- The container is paused whenever the host runs git or tests. A change to `.git/config`, `.git/hooks` or worktree git pointers during a run aborts the loop: the container is removed, the worktree left for inspection, and `.sandcastle/git-changed` blocks the next run. Once `.git` is checked, delete the flag and the issue's branch.
- Handoff: the issue moves from `ready-for-agent` to `ready-for-human` and gets a comment, then the loop moves on.
  - Attempt budget spent: the branch is pushed as a `[#n] - Handoff: …` PR that `Refs` the issue and holds the last Attempt's filtered feedback; if it ran out in review, the last green commit too. With no commits, or if the PR fails, the feedback goes in the comment.
  - Diff guard: the branch stays local and the comment lists the guarded files, plus the last green commit if it tripped in review.
  - To requeue: close the PR, delete the branch on GitHub and locally (with its worktree), relabel the issue `ready-for-agent`.
- Logs: `.sandcastle/logs/` (Implementer and Reviewer runs, raw Host test output). DerivedData: `~/Library/Caches/DailyQuest-sandcastle/<branch>/`, deleted when the issue's run ends.

### Revision

To have the loop revise one of its PRs: comment on the PR (inline threads, conversation comments or a review body), then move the PR's label from `ready-for-human` to `ready-for-agent`. The issue's label stays as it is.

- Picked: open PRs labelled `ready-for-agent` on an `issue/<n>-*` branch of this repo whose issue is open, oldest first, before any Eligible issue.
- Fed to the Implementer: every unresolved inline thread with its replies, plus conversation comments and review bodies newer than the last Revision's summary. Only authors with write access count. None found: a note on the PR, back to `ready-for-human`.
- Before the session the host sets the local branch to the pushed one and merges `main` into it. A local branch with unpushed work is left alone and the PR skipped with a comment.
- The Implementer, alone (no Reviewer), gives every comment a verdict before editing: `fixed`, `declined` (stale, against the issue or standards, or outside the PR's change) or `question`. Valid comments are fixed with the tdd skill. Then the Diff guard, against `main`, and the Host test run; failures go back to it, on a fresh Attempt budget.
- Green: the host pushes, replies in each thread, resolves the `fixed` ones, and posts one summary comment that answers the unthreaded comments and names the log. No commits and nothing merged: replies only, no Host test run.
- Handoff (Attempt budget, Diff guard, or a conflict with `main`): nothing is pushed or answered, the local branch goes back to the pushed one, and one comment says why.
- Either way the PR ends on `ready-for-human`. Relabel it `ready-for-agent` for another round.
- Logs: `.sandcastle/logs/issue-<n>-revision-<k>-implementer-<run>.log`.

## Tests

```bash
npm --prefix .sandcastle test
```
