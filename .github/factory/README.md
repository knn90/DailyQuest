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
- [`after-test.yml`](../workflows/after-test.yml) (`test-job/after-test.ts`), its own token so test jobs never write:
  - A job failed or timed out on an `agent/` PR's latest commit → `agent:blocked` + run link.
  - Otherwise a job never got a runner → rerun failed jobs, up to 3 tries; then one comment, no label.

## Implement

[`agent-implement.yml`](../workflows/agent-implement.yml): `agent:implement` on an issue → draft PR. Adapted from Matt Pocock's [`mattpocock/sandcastle@5c27fb1`](https://github.com/mattpocock/sandcastle/tree/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c) under his [MIT licence](implement/LICENSE).

- `implement/start.ts`: refuses before any Claude use (no `## Acceptance criteria`, open blocker, sub-issues, open PR closing it) → `agent:blocked` + reasons. Else `agent:implement`, `ready-for-agent`, `agent:blocked` off, `agent:in-progress` on.
- `implement/implement.ts`: the agent, on `agent/issue-<n>-<slug>`. Its step alone gets `CLAUDE_CODE_OAUTH_TOKEN`, and no GitHub token. It shares the Mac with later steps that hold `FACTORY_PAT` (accepted in #388); scripts after it run from a copy made before it, against the base commit recorded before it, which stops accidents, not a hostile agent.
- `implement/check-branch.ts`: refuses a change under `.github/`, no commits, uncommitted work. Before the push.
- Push is `--force`: a retry overwrites its own `agent/` branch.
- `implement/open-pr.ts`: draft PR, body `Closes #n.` + the agent's `pr`-skill body, then `agent:review`.
- `implement/finish.ts`: `agent:in-progress` off; a failed or cancelled run → `agent:implement` off, `agent:blocked` + reason + run link. Re-add `agent:implement` to retry.
- GitHub calls use `FACTORY_PAT`: what the default token does starts no workflow.
- `labels/create-labels.ts`: creates the `agent:*` labels.

## Run locally

```bash
npm --prefix .github/factory ci
bash .github/factory/test-job/factory.sh
```
