# Factory scripts

Scripts the Factory's workflows call. Every decision lives here, not in workflow YAML; tests fake only `gh` (`shared/fake-gh.ts`).

## Test job

- [`test.yml`](../workflows/test.yml): check `Test` on every PR commit. Clean `macos-26`, no secrets, read-only token, 10 minutes.
- Tests only what the PR touches (`test-job/platforms.ts`):
  - `ios/`: every package's tests and the app build (`test-job/ios.sh`)
  - `android/`: unit tests, debug build, Lint (`test-job/android.sh`)
  - `.github/`: these scripts' tests and typecheck (`test-job/factory.sh`)
  - The test job itself (`test.yml`, `test-job/` scripts other than `.ts`): all three
- [`block-red-factory-pr.yml`](../workflows/block-red-factory-pr.yml): red `Test` on an `agent/` PR's latest commit → `agent:blocked` + run link. Separate workflow, so the test job never holds a write token.

## Run locally

```bash
npm --prefix .github/factory ci
bash .github/factory/test-job/factory.sh
```
