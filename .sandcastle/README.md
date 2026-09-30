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

- `.sandcastle/.env` is the container's env; every key in it is injected. Only `CLAUDE_CODE_OAUTH_TOKEN`, from `claude setup-token`.
- `.sandcastle/host.env` is the host orchestrator's env. Only `GH_TOKEN`: a fine-grained PAT on `knn90/DailyQuest` with Issues, Pull requests and Contents read/write.

Rebuild the image after changing `Dockerfile`.

## Smoke run

From the repo root:

```bash
npx --prefix .sandcastle tsx .sandcastle/smoke.ts
```

Passes when the host reads an issue with `GH_TOKEN`, the container has no GitHub token, and an Opus agent in the container reads the repo and lists its mattpocock-skills.
