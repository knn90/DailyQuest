# Factory scripts

Scripts the Factory's workflows call. Every decision lives here, not in workflow YAML; tests fake only `gh` (`shared/fake-gh.ts`). `setup/` is the composite action that installs them.

## Test job

- [`test.yml`](../workflows/test.yml): runs on every PR commit. No secrets, read-only token, 10 minutes per job.
- `Choose platforms` (`test-job/platforms.ts`) picks what the PR touches; each runs in parallel:
  - `ios/`: every package's tests and the app build, `macos-26` (`test-job/ios.sh`)
  - `android/`: unit tests, debug build, Lint, `ubuntu-latest` (`test-job/android.sh`)
  - `.github/`: these scripts' tests and typecheck, `ubuntu-latest` (`test-job/factory.sh`)
  - The test job itself (`test.yml`, `test-job/` scripts other than `.ts`): all three
- `Test` (`test-job/verdict.ts`): the one check. Green only if every needed platform passed; else says why per job (no runner, tests failed, timed out). Its token: `actions: read`.
- [`after-test.yml`](../workflows/after-test.yml) (`test-job/after-test.ts`), from `main`'s code, never the PR's, with an App token (actions, issues, PRs) so test jobs never write and its reruns start `After Test` again:
  - A job failed or timed out on an `agent/` PR's latest commit → `agent:blocked` + run link.
  - Otherwise a job never got a runner → rerun failed jobs, up to 3 tries; then one comment, no label.

## Implement

[`agent-implement.yml`](../workflows/agent-implement.yml): `agent:implement` on an issue → draft PR. Adapted from Matt Pocock's [`mattpocock/sandcastle@5c27fb1`](https://github.com/mattpocock/sandcastle/tree/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c) under his [MIT licence](implement/LICENSE).

Four jobs; only `build` sees Claude, only `start`, `publish` and `finish` see a GitHub token:

- `start` (Linux), `implement/start.ts`: refuses before any Claude use (labeller or author without write access, no `## Acceptance criteria`, open blocker, sub-issues, open PR closing it) → `agent:blocked` + reasons. Else locks the issue (until `finish`), `agent:implement`, `ready-for-agent`, `agent:blocked` off, `agent:in-progress` on, and snapshots title, body and comments by people with write access, HTML comments stripped, as the `issue` artifact. Nothing later re-reads the issue.
- `build` (Mac), `implement/implement.ts`: the agent, on `agent/issue-<n>-<slug>`, from the snapshot fenced as untrusted data. Its job's one secret is `CLAUDE_CODE_OAUTH_TOKEN`, scrubbed from subprocesses; no GitHub token. Accepted risk: code the agent writes and runs can still reach that token. `implement/agent-policy.ts` installs managed settings first (defence in depth, not the boundary: builds run arbitrary code): `dontAsk`, edit/git/Xcode/Gradle allowed, web, `gh`, `curl`, `git push`, `sudo` denied, repo permission rules ignored. No cache is saved from this job. `implement/hand-off.ts` refuses tracked files left uncommitted (untracked output is fine), then bundles the commits as the `build-output` artifact with the PR body.
- `publish` (Linux): fresh checkout, runs nothing the agent wrote. `implement/check-branch.ts` fetches the bundle and refuses changes under `.github/`, `.sandcastle/`, any `.claude/` or `docs/agents/`, any `CLAUDE.md`, `CLAUDE.local.md`, `AGENTS.md`, `.mcp.json`, `.gitmodules`, a `CODEOWNERS` GitHub reads (any case: Macs ignore it), or no commits. `implement/push.ts` pushes only to this issue's `agent/` branch, `--force-with-lease` on where that branch stood at `start`: a retry overwrites its own branch, never one pushed to meanwhile. `implement/open-pr.ts`: draft PR, body `Closes #n.` + the agent's `pr`-skill body, then `agent:review`.
- `finish` (Linux), `implement/finish.ts`: unlocks the issue, `agent:in-progress` off; a failed or cancelled job → `agent:implement` off, `agent:blocked` + reason (quoted, capped: the agent may have written it) + run link. Re-add `agent:implement` to retry.
- GitHub calls act as the `dailyquest-factory` GitHub App (installed on this repo only): each of `start`, `publish`, `finish` mints its own 1-hour installation token (`actions/create-github-app-token`, revoked when the job ends), narrowed to what that job needs, from variable `FACTORY_APP_ID` and secret `FACTORY_APP_PRIVATE_KEY`. What the default token does starts no workflow; what the App does does. The App has no Workflows permission, so it can't push `.github/workflows/` changes. Its commits author as `dailyquest-factory[bot]`.
- `labels/create-labels.ts`: creates the `agent:*` labels.

## Run locally

```bash
npm --prefix .github/factory ci
bash .github/factory/test-job/factory.sh
```
