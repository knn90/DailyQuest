# What Sandcastle offers for sharing one loop across repos

Research for #270 (map #269). Checked 2026-10-08.

Sources, all primary:

- **Installed**: `.sandcastle/node_modules/@ai-hero/sandcastle` 0.12.0 (`package.json`, `dist/index.d.ts`, `dist/templates/`).
- **npm**: `npm view @ai-hero/sandcastle` (versions, dist-tags, publish times).
- **Upstream**: [mattpocock/sandcastle](https://github.com/mattpocock/sandcastle) at [`c757af9`](https://github.com/mattpocock/sandcastle/tree/c757af9a2e49eb8aacd7345f626273584c36ba39) (`main`, 2026-10-07). Paths below (`README.md`, `src/…`, `docs/adr/…`, `CHANGELOG.md`) are in that tree.

## Short answer

Sandcastle is a library plus a one-shot scaffolder. It has no mechanism for packaging, publishing or updating a loop. What it does give a shared loop:

- a `cwd` option, so a loop that lives anywhere can target any repo;
- a public custom-provider API, so the Tart provider can ship inside a shared package;
- inline `prompt` strings, so prompts need no files in the consuming repo.

Everything else about sharing (distribution, per-repo configuration, updates) the loop builds itself.

## Versions

- 0.12.0 is the latest release: npm `dist-tags.latest` = `0.12.0`, published 2026-06-29. GitHub's latest release is `v0.12.0` too.
- 0.11.0 was never published to npm (versions go 0.10.0 → 0.12.0); its changes are in `CHANGELOG.md` and shipped with 0.12.0.
- After 0.12.0: 15 commits on `main`, none touching `src/`. The only pending changeset is a README fix (`.changeset/fix-readme-quick-start-step-numbering.md`). Nothing changes the answer.

## What Sandcastle provides

### `sandcastle init` and templates

- CLI commands, complete list (`src/cli.ts`): `init`, `docker build-image`, `docker remove-image`, `podman build-image`, `podman remove-image`. No `update`, `upgrade`, `eject` or `sync`.
- `init` copies one of five built-in templates into `.sandcastle/` (`blank`, `simple-loop`, `sequential-reviewer`, `parallel-planner`, `parallel-planner-with-review`), plus a Dockerfile/Containerfile, `.env.example`, `.gitignore` (README, "Templates", "`sandcastle init`").
- `--template` takes a built-in name only. `getTemplateDir` in `src/InitService.ts` looks the name up in a hardcoded `TEMPLATES` list and resolves it inside the package's own `dist/templates/`; any other name fails with `Unknown template`. No path, git URL or npm package is accepted.
- `--sandbox` accepts `docker` or `podman` only (README option table). A Tart loop cannot be scaffolded by `init`.
- `init` errors if `.sandcastle/` exists (`src/InitService.ts`: ".sandcastle/ directory already exists. Remove it first…"). It is one-shot: a scaffolded copy has no upgrade path.
- Upstream decided templates are verbatim copies that share no code: [ADR 0009](https://github.com/mattpocock/sandcastle/blob/c757af9a2e49eb8aacd7345f626273584c36ba39/docs/adr/0009-templates-no-shared-code.md) ("a template directory is the unit of distribution", "Duplication between templates is expected and welcome", shared helpers as public exports rejected).

So Sandcastle's own distribution model is copy-then-own. It is the "template" option of #273, restricted to upstream's five templates.

### Config file

- None. No source file reads a config file; all options are arguments to `run()`, `createSandbox()`, `createWorktree()`, `interactive()`.
- `docs/content/docs/configuration.mdx` describes a `.sandcastle/config.json` (`agent`, `maxIterations`). It dates from 2026-03-25 and nothing in `src/` reads `config.json`: stale.
- `ideas/config-and-hooks.md` sketches a config file as an idea; unbuilt. Hooks exist, but as a `hooks` option on the API (README, "Hooks").
- `.sandcastle/` holds, by convention: `.env` (every key is injected into the sandbox; `process.env` is a fallback only for keys declared there, `src/EnvResolver.ts`), `logs/`, `worktrees/`, `patches/`.

### `cwd`: one process, any repo

- `run()`, `interactive()`, `createSandbox()`, `createWorktree()` take `cwd?: string`: "Host repo directory. Replaces `process.cwd()` as the anchor for `.sandcastle/worktrees/`, `.sandcastle/.env`, `.sandcastle/logs/`, `.sandcastle/patches/`, and git operations" (`dist/index.d.ts`, `RunOptions.cwd`).
- [ADR 0002](https://github.com/mattpocock/sandcastle/blob/c757af9a2e49eb8aacd7345f626273584c36ba39/docs/adr/0002-cwd-option.md) names the use case: "Callers orchestrating multiple repos from a single Node process".
- `promptFile` is not re-rooted under `cwd`; it resolves against `process.cwd()`. The CLI has no `--cwd`.
- Consequence: the loop's code need not live in the target repo. The target repo still gets a `.sandcastle/` folder for `.env`, logs and worktrees.

The loop already passes `cwd: repoRoot` (`loop/sandcastle-agents.ts`), but derives `repoRoot` and `configDir` from `import.meta.url` (`loop/host.ts`), i.e. from where the loop's source sits.

### Sandbox providers

- Built in, as subpath exports (`package.json` `exports`): `docker`, `podman` (bind-mount), `vercel`, `daytona` (isolated), `no-sandbox`. `daytona` is exported but absent from the README's provider table.
- None runs macOS. Open requests: Apple Containers ([#1017](https://github.com/mattpocock/sandcastle/issues/1017)), Docker Sandboxes ([#372](https://github.com/mattpocock/sandcastle/issues/372)), docker-compose ([#471](https://github.com/mattpocock/sandcastle/issues/471)). No Tart or macOS-VM issue found.
- Custom providers are a public, documented API: `createBindMountSandboxProvider`, `createIsolatedSandboxProvider` (README, "Custom Sandbox Providers"). A provider is a plain value passed as `sandbox:`; nothing ties it to the repo it runs against, so it can live in any package.
- `sandbox.exec()` on the `createSandbox()` handle is public since 0.12.0 (`CHANGELOG.md`); the loop's Test runs use it.

### Packaging a loop as a dependency

- Not documented and not supported by any feature. No preset, plugin or "extends" concept; no issue asking for one was found (searched upstream issues for template, monorepo, preset, reusable, "multiple repos", "config file").
- Not prevented either: Sandcastle is an ordinary ESM library (`main`/`exports`, one runtime dependency, optional peers `@vercel/sandbox`, `@daytona/sdk`), so a loop package can depend on it like any other package.
- Inline `prompt: "…"` strings are passed literally, with no file lookup (README, "Prompt resolution"). The loop uses these, so prompts travel with the code.

## What the loop keeps building itself

Not provided by Sandcastle at any version:

1. **Distribution and updates.** How a repo takes the loop in and gets a new version (#273's question).
2. **Per-repo configuration.** Sandcastle has no config file, so the loop needs its own seam for what is now hardcoded: repo slug and URL, base VM name, VM prefix, model (`loop/host.ts`); platform folders, standards files, simulator (`loop/platforms.ts`); Test run commands (`loop/xcode-test-run.ts`, `loop/gradle-test-run.ts`); base image setup (`setup-image.ts`); prompts that name DailyQuest docs.
3. **Locating the target repo.** `repoRoot`/`configDir` from `import.meta.url` break once the loop lives in `node_modules` or another checkout; they must come from `process.cwd()` or an argument.
4. **The Tart provider** (`loop/tart.ts`) and base-VM build: no upstream macOS provider.
5. **The whole loop.** Issue tracker, labels, PRs, Revision, Auto-merge, Attempt budget, Test runs, git-bundle return: all loop code; Sandcastle only runs an agent in a sandbox and returns commits.
6. **Host env.** Sandcastle reads only `<cwd>/.sandcastle/.env`, for the sandbox. `host.env` (`GH_TOKEN`) and its checks are the loop's.
7. **Per-repo files that stay in each repo regardless.** `.sandcastle/.env`, `host.env`, `.gitignore` for `logs/`, `worktrees/`, `runs/`.

## Not verified

- Whether `tsx` runs the loop's TypeScript from inside `node_modules` (an npm git dependency without a build step). Outside Sandcastle; belongs to #273.
- Upstream roadmap beyond open issues and the repo: no statement found for or against shareable loops.
- Issue search was by keyword through the GitHub API, not a read of every issue.
