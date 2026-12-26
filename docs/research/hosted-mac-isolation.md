# Isolating the loop's agents on a GitHub-hosted Mac

Research for [#379](https://github.com/knn90/DailyQuest/issues/379), map [#376](https://github.com/knn90/DailyQuest/issues/376). Read 2026-12-26. Options and trade-offs; the decision is a later ticket's.

**Tested** = I ran it, on a local Mac (macOS 26.4, Xcode 26.4), not on a hosted runner. **Inference** = my conclusion from the sources. Who can trigger a run and what leaks through logs: see [#378's findings][r378].

## Answer

- **Only a job boundary keeps a write token away from agent code on a hosted Mac.** Every same-runner option leaves the token on a machine where agent code runs, usually with passwordless `sudo`.
- **Seatbelt can't be that boundary for an iOS project.** Sandcastle's `seatbelt()` stops Xcode and the simulator working. A looser profile makes them work, but code running in the simulator is then outside the sandbox (**tested**).
- **Recommended:** three jobs: read (Linux) → agents (Mac, `permissions: {}`, runner is the Sandbox) → publish (Linux, write token). Commits cross as a git bundle.
- **`afk-loop` nearly fits:** it makes no Tracker call while a session is open, so the cut already exists. Tart details leak into 13 other files.
- **New weakness:** the loop would share a machine with the agents, so its "Test run passed" becomes an untrusted claim. A clean Test-run job fixes that, at the cost of a second Mac job.

## What is reachable on a hosted Mac

| Thing | Fact |
| --- | --- |
| `sudo` | Passwordless on macOS runners ([docs][runners]); the image grants it to the whole `admin` group ([configure-machine.sh:100][img-sudo]) |
| Runner memory | GitHub: the `GITHUB_TOKEN` and referenced secrets "can be harvested by a determined attacker" ([docs][compromised]). The image turns on developer mode ([configure-machine.sh:10][img-dev]), and `Runner.Worker` v2.339.1 for arm64 is ad-hoc signed with no hardened runtime (checked with `codesign`). **Inference:** assume agent code can read it. Not attempted |
| `GITHUB_TOKEN` | Made for every job, and in `github.token` even if never passed on ([docs][token], [secure use][secure-use]). `permissions: {}` turns off every permission ([syntax][syntax]). So an agent job always has *a* token; it can be a powerless one |
| Checkout credentials | `actions/checkout` persists the token by default, now in a file under `$RUNNER_TEMP` ([README:16,33][checkout]). Needs `persist-credentials: false` |
| `ACTIONS_RUNTIME_TOKEN` | Given to JavaScript actions ([NodeScriptActionHandler.cs:57][node-handler]), not to `run:` steps ([ScriptHandler.cs][script-handler]), but `Runner.Worker` holds it. It can write **and delete** artifacts of the same run: `overwrite: true` does exactly that ([upload-artifact][upload]) |
| OIDC token | Request variables appear only with `id-token: write`; leave it out unless Claude auth needs it |
| Cache | A run from `issues` gets read-only access to default-branch caches; `cache-mode: read` or `none` makes that explicit ([caching][cache]). Never set `cache-mode: write` on the agent job |
| Claude credential | Reachable by agent code in every option here. `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` helps, but leaves GitHub tokens in place ([env vars][env-vars]) |

## Options

| | Keeps the rule? | Xcode + simulator | Cost |
| --- | --- | --- | --- |
| **A. Separate jobs** | **Yes**, if the agent job's token has no permissions | Yes, native | Two short Linux jobs; medium loop change |
| **B. Seatbelt, one runner** | **No** for iOS | Not with `seatbelt()`; with a loose profile yes, but it leaks | High: own profile, upkeep per Xcode |
| **C. Second macOS user, one runner** | Partly; same kernel | Unknown, needs a prototype | Medium to high |
| **D. Other Sandcastle providers** | Yes, but no use here | **No**, all Linux | n/a |
| **E. `noSandbox()`, one job with a write token** | **No** | Yes | Lowest |

Standard hosted runners are free for public repos ([billing][billing]), so cost here is time and one of the 5 concurrent macOS jobs.

### A. Separate jobs

```yaml
jobs:
  read:      # ubuntu, issues: read, pull-requests: read
  agents:    # macos-26, needs: read, permissions: {}, cache-mode: read, only the Claude credential
  publish:   # ubuntu, needs: [read, agents], contents/issues/pull-requests: write
```

- **Isolates:** the write token exists only on a different, fresh machine. Runner memory, `sudo` and runtime-token theft in the agent job yield nothing that can write to the repo.
- **Doesn't isolate:** the Claude credential, the open network, this run's artifacts, and the loop process itself (see [the trust shift](#the-trust-shift)).
- **Precedent:** GitHub's own Agentic Workflows run the agent job read-only, package commits as a git bundle artifact, and let a separate job with write permission validate and publish ([architecture][ghaw-arch], [PR flow][ghaw-pr]). It doesn't support macOS runners ([FAQ][ghaw-faq]), so the pattern is reusable, the tool isn't.
- **Rule wording:** strictly, a token is still reachable, with no permissions. On a public repo that adds nothing a stranger lacks (**inference**). The rule would become "no GitHub token *with any permission*".
- **Checkout:** `permissions: {}` plus an anonymous clone of the public repo, or `contents: read` with `persist-credentials: false`. Which of these `actions/checkout` accepts with `{}`: not tested.

### B. Seatbelt on one runner

- **It exists and is released:** `seatbelt()` shipped in Sandcastle 0.13.0 ([changelog][sc-changelog]); npm latest is 0.20.0. `afk-loop` pins 0.12.0, which lacks it.
- **What it blocks:** deny by default. Writes only to the worktree, git dirs, a private home and temp dir; a clean env; no root; process listing blocked ([kinds of sandbox][sc-kinds], [profile][sc-profile]).
- **What it doesn't:** Sandcastle's docs call it weaker than Docker Desktop, share localhost and the network, say not to rely on it for the Keychain, and note that detached processes survive close ([same][sc-kinds]).
- **`macos-live.yml` proves less than it seems:** Claude, Chromium, FSEvents, `mktemp`, Podman's socket. No check builds with Xcode or boots a simulator ([workflow][sc-live]).

**Tested** with 0.20.0 on a scratch Swift package:

| Run | Result |
| --- | --- |
| Default `seatbelt()`: `swift build`, `xcodebuild build` | Fail: module and package caches not writable, no simulator service |
| Default: `simctl list` | Fails: `CoreSimulatorService connection became invalid` |
| With caches and `~/Library/Developer` mounted, `fsevents`, CoreSimulator Mach names allowed | `swift build --disable-sandbox` works. `xcodebuild` and `simctl` still fail |
| Own loose profile (allow all, deny reading one folder), manifest sandbox off | `xcodebuild test` passes on the simulator |
| Same profile: `cat` a file in the denied folder | Denied |
| Same profile: a **test in the simulator** reads that file | **Reads it** |

- Likely cause of the third row: the profile ends by denying every XPC service lookup, after the opt-ins ([seatbeltProfile.ts:260][sc-profile]). **Inference.**
- Cause of the last row, **inference:** simulator processes are started by CoreSimulator's service, not by the sandboxed `xcodebuild`, so they don't inherit the profile.
- Seatbelt doesn't nest, so SwiftPM's own manifest sandbox must be switched off, and plugins' too.
- **So:** a profile loose enough for the Test run lets the branch's code run as the runner user, with `sudo`. It works as an accident guard, not as this rule's boundary.

### C. A separate macOS user

Loop runs as the runner user and holds the token; agents and Test runs run as a new standard user.

- **Should isolate** (**inference**): no `sudo`, since only `admin` has it; no reading of the runner user's processes or private files; and simulator processes would belong to the second user, which Seatbelt can't achieve.
- **Doesn't:** same kernel, `/tmp`, localhost and network. One local privilege bug exposes a write token. File modes under the runner's home and `$RUNNER_TEMP` need auditing.
- **Unknown:** whether the simulator works for a user with no login session on the hosted image. No primary source found.
- **Best use:** inside A's agent job, to protect the loop's own readings rather than a token.

### D. Other Sandcastle providers

- `docker()`, `podman()`, `bwrap()`: Linux, and hosted arm64 Macs have no nested virtualization ([limits][mac-limits]).
- `e2b`, `modal`, `sprites`, `vercel`, `daytona`, `cloudflare`: hosted Linux ([kinds][sc-kinds]). No Xcode.
- **No macOS VM provider**, released or not: `main` and the 1.0 prerelease branch (`release/v1` at `9bd3989`) have none, and the community list is empty ([list][sc-community]).
- They could still run an Android-only issue on Linux.

### E. `noSandbox()` with the runner as the Sandbox

- Sandcastle names a throwaway CI runner as the case for it, and says it "hides nothing" ([kinds][sc-kinds]). It passes on the whole process env ([no-sandbox.ts:274][sc-nosandbox]).
- **Alone it breaks the rule.** Matt Pocock's `agent-implement.yml` does this: job-wide `GH_TOKEN`, `contents: write`, persisted checkout token, `noSandbox()` ([workflow][sc-implement], [script][sc-implement-ts]). His 1.0 branch moves to `bwrap()`, precisely so the agent can't read `GH_TOKEN` from other processes ([workflow:138][sc-implement-v1]). That fix is Linux-only.
- **Inside A's agent job it is fine:** there is no useful token to hide.
- [ADR 1][adr1] rejected `noSandbox()` because the Host was a personal Mac with a keychain and GitHub credentials. A hosted runner has neither.

## The trust shift

Under [ADR 2][adr2] the loop runs on the Host and reads exit codes from outside the VM. With A + `noSandbox()`, loop and agents share one user on one machine. Agent code could rewrite the loop's result, its logs, or the bundle before upload. So **everything from the agent job is a claim**: the green Test run, the Reviewer's verdict, the Behavior check.

| Fix | Gives | Costs |
| --- | --- | --- |
| None; the human reviews | ADR 2 already accepts that an agent can tamper with the toolchain | Must say "reported by the agent job" on the PR |
| **Clean Test-run job**: fresh Mac, `permissions: {}`, no Claude credential, runs the bundle's head | A Test run result the agents couldn't forge | A second Mac job and a cold build; time from [#380](https://github.com/knn90/DailyQuest/issues/380) |
| C inside the agent job | The loop's own readings, if it works | Prototype |

The clean job's verdict must travel as the job's `result`, not an artifact, because the branch's code runs there too. It proves the toolchain is clean, not that the tests are honest.

## What changes in `afk-loop`

Lines at [`35e0f11`][loop].

### Seams that already exist

- **`Tracker`, `Agents`, `TestRunner`** are interfaces passed to `runAfkLoop` (`afk-loop.ts:67,152,158,200`).
- **The cut is already there.** Tracker reads happen before the session (`:229`, `:239-243`), Tracker writes after it (`:270-273`). `runSession` and `spendAttempts` take no Tracker (`:288-383`).
- **`SandboxExec`** (`:95`) is all a `Platform`'s steps see, so a project's Test run doesn't change ([ADR 4][adr4]).
- **Sandcastle's provider** is swappable at one line (`sandcastle-agents.ts:95`).

### What blocks the split

- `loadHostEnv` demands `GH_TOKEN` (`host.ts:55`), and `run` calls it first (`run.ts:34`).
- `Agents.start` fetches from GitHub with `gh`'s credentials (`sandcastle-agents.ts:228`). Preflight mixes a fetch, label checks and local checks (`preflight.ts:61-68`).
- `Outcome` can't be written as JSON: it carries `Platform` objects with functions (`afk-loop.ts:187`). Send names.
- Log and evidence paths are Host-relative and printed in PRs and Handoffs (`afk-loop.ts:421,469`; `behavior-check.ts:159-166`). The runner is gone by then.
- "Kept" local branches and Leftovers (`afk-loop.ts:262-267`) mean nothing on a fresh runner.
- One run works up to 5 issues (`:208`). A labelled run works one, given by number.

### Tart details that leak past `tart.ts`

| Where | Leak |
| --- | --- |
| `sandcastle-agents.ts:13,88-119,127-131,153-165,176` | Git, shell, bundle and evidence go through `guestExec(vm, …)`, beside Sandcastle's handle instead of through it |
| `host.ts:7,58-76`, `run.ts:35,37`, `smoke.ts:28,32` | Tart check, leftover VM sweep, VM names |
| `loop-config.ts:3-9,14,28,42,46`, `cli.ts:20` | `image` is required; `vms` is on every `Loop` and used to validate it |
| `behavior-check.ts:1`, `verifier-prompt.ts:4,47,59`, `smoke.ts:10` | Hardcoded guest evidence path (`/Users/admin/…`) |
| `prompt-parts.ts:75` | Tells agents they are in "a macOS VM" |
| `platforms.ts:2`, `skills-plugin.ts:3`, `index.ts:7` | `quote` and `timedOutExitCode` only live in `tart.ts` |
| `build-image.ts`, `cli.ts:9-12` | A Tart-only command; its provisioning (Claude Code, skills plugin, warm caches) is needed everywhere |

### What an environment would have to supply

Input for [#382](https://github.com/knn90/DailyQuest/issues/382), not a design:

1. **Check** that it can run here, and **sweep** what an old run left.
2. **Open** for a branch at a base commit; **close**.
3. A **Sandcastle provider**, for agent runs.
4. **`exec`** with working dir, timeout and the timed-out exit code.
5. **Repo path, evidence path**, and a way to **copy files out** (a no-op when the filesystem is shared).
6. A **description** for the prompts.
7. **Provisioning**: Claude Code, skills plugin, git identity.

Publishing is a second, separate seam: a Tracker that acts at once, or one that writes a result for a later job.

| Option | Change in `afk-loop` |
| --- | --- |
| A | Split `run` into three commands (read, work, publish), a JSON result, the seam above. Loop rules untouched |
| B | The seam, Sandcastle 0.12 → 0.20, own profile |
| C | The seam, own provider that runs as the second user, user setup |
| E alone | The seam only |

`noSandbox()` works in place on the host, so ADR 2's bundle copy-out per agent run goes; the bundle moves to the job boundary. `noSandbox()` with `createSandbox` is already in 0.12.0, so A needs no upgrade.

## Checking untrusted output

Rule: the publish job never builds, runs or sources anything from the agent job. gh-aw states the same ([artifacts][ghaw-artifacts]).

**Inputs**
- Issue number, base commit, branch name: from the event or the read job's **outputs**, never from an artifact. The agent job could replace artifacts, the read job's too (**inference** from `overwrite`).
- An artifact's digest proves transport, not origin: the agent job made it.
- Run `afk-loop` and `loop.config.ts` from the base branch. The config is imported and executed (`cli.ts:18-22`).
- Download to an empty folder outside the checkout, and don't follow symlinks.

**Commits**
- Cap the size, then `git bundle verify`; expect exactly one head.
- Fetch into a bare clone with `fetch.fsckObjects=true` and hooks off, as the loop does now (`sandcastle-agents.ts:117`, `host.ts:107`). No checkout.
- Head is a 40-character id, descends from the base commit, and has a sane commit count.
- Push one refspec, `<sha>:refs/heads/issue/<n>-…`, no force.
- List changed paths from git, not from the result file. Flag or refuse symlinks and submodules, and edits to `.github/`, `.sandcastle/`, `.claude/`, `CLAUDE.md`, lockfiles and build scripts. gh-aw protects a similar list by default ([protected files][ghaw-protected]).
- `GITHUB_TOKEN` can't push workflow-file changes ([gh-aw][ghaw-pr]). Such an issue should be a Handoff, not a failed push.
- Check commit messages for closing keywords: they close issues on merge ([docs][closing]). The loop only cleans the PR draft (`afk-loop.ts:410`).

**Text**
- Parse the result against a strict schema with length caps. The publisher writes the frame (`Closes #n`, "Verified…"); agent text only fills marked parts.
- Neutralise `@mentions`, HTML comments, closing keywords and remote images.
- Pass text as files or arguments, never through `${{ }}` in `run:` ([secure use][secure-use]).
- Labels come from a fixed map of outcomes, never from agent text.
- Scan text and diff for token patterns. The publish job doesn't hold the Claude credential, so it can't match it exactly.

**Screenshots and video**
- Keep today's checks: only files in the manifest, no `/`, right extension, video cap (`behavior-check.ts:70-90`).
- Add: names matching `^[a-z0-9][a-z0-9._-]*\.(png|mp4)$`, regular files only, real type by magic bytes, a cap per file and in total.
- `gh pr create --attach` may not work with the job's token: the endpoint "accepts tokens from only some GitHub Apps" ([client.go][gh-attach]). Not tested. Fallbacks: a run artifact (sign-in needed), an evidence branch, or an App token in the publish job.

## Recommendation

**A, with `noSandbox()` in the agent job.** It is the only option that keeps the rule with Xcode and the simulator working, needs no Sandcastle upgrade or custom sandbox, and follows GitHub's own design. It also leaves Tart, or anything else, pluggable behind the same seam.

- **Start without the clean Test-run job**, worded honestly on the PR, since a human merges everything in v1.
- **Add it before auto-merge.** An unattended merge must not rest on a result the agents could forge.
- **Don't spend on Seatbelt** for iOS. Prototype C only if the loop's own readings must be trusted without a second Mac job.

### For the deciding ticket

1. Is "no GitHub token with any permission" an acceptable form of the rule?
2. Clean Test-run job now, or only before auto-merge?
3. Edits to protected paths: Handoff, or a PR with a loud finding?
4. Where does Behavior evidence go if `--attach` refuses the job's token?

### Not known

- Everything marked tested, on a real hosted runner.
- `actions/checkout` under `permissions: {}`; `gh --attach` with `GITHUB_TOKEN`.
- Simulator under a second user on the hosted image.
- Whether one job fits a full session in 6 h, with up to 3 failed Attempts, review and Behavior check: needs [#380](https://github.com/knn90/DailyQuest/issues/380).

[r378]: https://github.com/knn90/DailyQuest/blob/research/public-repo-agent-security/docs/research/public-repo-agent-security.md
[runners]: https://docs.github.com/en/actions/reference/runners/github-hosted-runners#administrative-privileges
[mac-limits]: https://docs.github.com/en/actions/reference/runners/github-hosted-runners#limitations-for-arm64-macos-runners
[img-sudo]: https://github.com/actions/runner-images/blob/21e90020d532b119cd1785586e036ba5e1e6f539/images/macos/scripts/build/configure-machine.sh#L100
[img-dev]: https://github.com/actions/runner-images/blob/21e90020d532b119cd1785586e036ba5e1e6f539/images/macos/scripts/build/configure-machine.sh#L10
[compromised]: https://docs.github.com/en/actions/concepts/security/compromised-runners
[token]: https://docs.github.com/en/actions/concepts/security/github_token
[secure-use]: https://docs.github.com/en/actions/reference/security/secure-use
[syntax]: https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#permissions
[cache]: https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching#cache-access-for-low-trust-workflow-triggers
[billing]: https://docs.github.com/en/billing/concepts/product-billing/github-actions
[closing]: https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue
[env-vars]: https://code.claude.com/docs/en/env-vars#what-the-subprocess-environment-scrub-removes
[checkout]: https://github.com/actions/checkout/blob/f548e57e544e1ff5a4c46bf1e1b8685f8e4a348a/README.md
[node-handler]: https://github.com/actions/runner/blob/55f52e57985ab40b2bce0e5747564787525abaae/src/Runner.Worker/Handlers/NodeScriptActionHandler.cs#L57
[script-handler]: https://github.com/actions/runner/blob/55f52e57985ab40b2bce0e5747564787525abaae/src/Runner.Worker/Handlers/ScriptHandler.cs#L313-L319
[upload]: https://github.com/actions/upload-artifact/blob/cf430e030ddbb5b0abf93d22962f4752f3646cd9/README.md#L100-L104
[ghaw-arch]: https://github.com/github/gh-aw/blob/820fa68ddd92670e325468985db7671d1d7f7efe/docs/src/content/docs/introduction/architecture.mdx
[ghaw-pr]: https://github.com/github/gh-aw/blob/820fa68ddd92670e325468985db7671d1d7f7efe/docs/src/content/docs/reference/safe-outputs-pull-requests.md
[ghaw-protected]: https://github.com/github/gh-aw/blob/820fa68ddd92670e325468985db7671d1d7f7efe/docs/src/content/docs/reference/safe-outputs-pull-requests.md#protected-files
[ghaw-faq]: https://github.com/github/gh-aw/blob/820fa68ddd92670e325468985db7671d1d7f7efe/docs/src/content/docs/reference/faq.md#why-are-macos-runners-not-supported
[ghaw-artifacts]: https://github.com/github/gh-aw/blob/820fa68ddd92670e325468985db7671d1d7f7efe/docs/src/content/docs/reference/artifacts.md
[sc-changelog]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/CHANGELOG.md
[sc-kinds]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/docs/guide/kinds-of-sandbox.md
[sc-profile]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/src/seatbeltProfile.ts#L251-L271
[sc-live]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/.github/workflows/macos-live.yml
[sc-community]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/docs/guide/community-providers.md
[sc-nosandbox]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/src/sandboxes/no-sandbox.ts#L274
[sc-implement]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/.github/workflows/agent-implement.yml
[sc-implement-ts]: https://github.com/mattpocock/sandcastle/blob/5c27fb12bd275d5b9d7a9adfecd557674e2eec0c/.sandcastle/agent-workflows/implement/implement.ts#L18
[sc-implement-v1]: https://github.com/mattpocock/sandcastle/blob/9bd3989ea0d616bf2c864038c285e4581fabe03a/.github/workflows/agent-implement.yml#L136-L140
[gh-attach]: https://github.com/cli/cli/blob/0c8853fe5d5b5ec65e967daaf026b1f8ea130771/internal/attachments/client.go#L28-L33
[loop]: https://github.com/knn90/afk-loop/tree/35e0f11490047eb29261f638a32e1abe596e9c7e/loop
[adr1]: https://github.com/knn90/afk-loop/blob/main/docs/adr/0001-docker-agents-host-tests.md
[adr2]: https://github.com/knn90/afk-loop/blob/main/docs/adr/0002-tart-vm-sandbox.md
[adr4]: https://github.com/knn90/afk-loop/blob/main/docs/adr/0004-test-run-steps-are-project-code.md
