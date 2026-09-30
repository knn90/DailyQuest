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

Works Eligible issues one at a time, up to the cap: an Opus Implementer in Docker on `issue/<n>-<slug>`, then the host pushes and opens a `ready-for-human` PR. Host test runs and review aren't wired in yet (#173, #175). Implementer logs: `.sandcastle/logs/`.

## Tests

```bash
npm --prefix .sandcastle test
```
