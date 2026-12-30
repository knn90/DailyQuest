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

## Run locally

```bash
npm --prefix .github/factory ci
bash .github/factory/test-job/factory.sh
```
