# Sandcastle

DailyQuest's setup for the AFK loop (#169). The loop itself is the [`afk-loop`](https://github.com/knn90/afk-loop) package, with its glossary, ADRs and tests; this folder holds only DailyQuest's details.

- [`loop.config.ts`](loop.config.ts): the name `dailyquest`, the repo, the base image (Cirrus Labs macOS + Xcode, a 68 GB pull the first time, 86 GB on disk), the Smoke issue, and the iOS and Android platforms with their Test run steps. iOS names the Verify skill [`verify-dailyquest`](../.claude/skills/verify-dailyquest/SKILL.md), so a branch changing `ios/` gets a Behavior check. Android is present once `android/gradlew` is on the branch.
- `package.json` and its lockfile, which pins the `afk-loop` commit. `npm --prefix .sandcastle install afk-loop@github:knn90/afk-loop` moves it to the latest `main`.
- `.env` and `host.env`, from their `.example` files.

Node lives here only; the repo root has no `package.json`.

## Setup

Needs Node 22+, an Apple Silicon Mac and [Tart](https://tart.run) (`brew install cirruslabs/cli/tart`).

```bash
npm --prefix .sandcastle ci
cp .sandcastle/.env.example .sandcastle/.env
cp .sandcastle/host.env.example .sandcastle/host.env
npx --prefix .sandcastle afk-loop build-image
```

Fill both env files from the comments in each. Rebuild the base VM `dailyquest-base` after changing the config's image or updating Xcode.

## Commands

From the repo root:

```bash
npx --prefix .sandcastle afk-loop smoke
npx --prefix .sandcastle afk-loop run [--cap 5]
```

From a subfolder, give `--prefix` the repo's `.sandcastle/`: `npx --prefix "$(git rev-parse --show-toplevel)/.sandcastle" afk-loop run`.

What each command does: [`afk-loop`'s README](https://github.com/knn90/afk-loop#readme).

## Tests

```bash
npm --prefix .sandcastle test
npm --prefix .sandcastle run typecheck
```
