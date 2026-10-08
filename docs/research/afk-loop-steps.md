# AFK loop: steps of one run and one iteration

Source: [knn90/afk-loop](https://github.com/knn90/afk-loop) at `281cf161307db390c2a2db7484bb11e5adabeb87` (main, read 2026-10-08).
Citations are `path:line` in that commit; permalink = `https://github.com/knn90/afk-loop/blob/281cf161307db390c2a2db7484bb11e5adabeb87/<path>#L<line>`.
Code read, nothing executed. "(inferred)" = deduced, not stated in source.

## Short answer

One run (`afk-loop run`):

1. **Start**: `npx --prefix .sandcastle afk-loop run [--cap N] [--auto-merge]`. CLI finds git root, requires `.sandcastle/loop.config.ts`, imports it. (`loop/cli.ts:24-28`, `loop/host.ts:33-43`)
2. **Checks, in order**: parse flags (cap default 5) → `.env` + `host.env` present, `CLAUDE_CODE_OAUTH_TOKEN` set, no GitHub token in `.env`, `GH_TOKEN` set → Tart installed, base VM `<name>-base` exists → preflight: fetch base branch, required files on `origin/<base>`, both labels exist → delete leftover `<name>-issue-<n>` VMs. (`loop/run.ts:40-45`)
3. **Loop while worked < cap** (`loop/afk-loop.ts:218`). One iteration:
   1. **Pick work**: lowest-numbered Revision PR not yet revised this run; else best Eligible issue (priority p0→p1→p2→none, then lowest number). Nothing → loop ends. (`loop/afk-loop.ts:219-221`)
   2. **Brief**: Host fetches up to 5 issues the body links (title, body, maintainer comments) to paste in prompts. (`loop/afk-loop.ts:222,231-234`)
   3. **Issue path** (`work`, `loop/afk-loop.ts:259-271`):
      1. Local `issue/<n>-*` branch that is not a Leftover → skip issue (`local-branch`). Leftovers discarded.
      2. Fetch base; clone VM `<name>-issue-<n>`, open Sandcastle sandbox on new branch `issue/<n>-<4-word-slug>`; abort if Sandbox has a GitHub token.
      3. **Implementer** agent run (tdd skill, commits `[#n] - …`).
      4. Host **inspects**: fetch Sandbox commits as git bundle; dirty tree / no commits / unchanged failing head = failed Attempt (or `no-commits` exit).
      5. **Test run** in same VM: steps of each present Platform whose folder the branch changes. Fail → filtered log back to Implementer, goto 3. Budget: 3 failures.
      6. Green → **Reviewer** agent run (code-review + codebase-design skills; fixes, lists unfixed, emits `<open-findings>N</open-findings>`).
      7. Inspect again. No new commits → done. New commits → Test run; fail → back to Reviewer ("fix only host-feedback"), same shared budget.
      8. **Drafter** agent run (pr skill) → `<pr-body>`; retried once if no draft; branch reset to tested commit.
      9. VM deleted.
      10. Host **pushes** branch, **opens PR** `[#n] - <title>` labelled `ready-for-human` (body: `Closes #n.` + draft + who worked it + unfixed findings + Verified line), removes `ready-for-agent` from issue.
      11. `--auto-merge` and green (Test run happened, no open finding): poll `mergeable`, `gh pr merge --merge`, poll issue closed. Conflict → Handoff.
      - Budget spent anywhere in 3-7 → **Handoff**: issue → `ready-for-human`, branch pushed as `[#n] - Handoff: …` PR (`Refs #n`), comment with last feedback + requeue steps.
   4. **Revision path** (`revise`, `loop/revision.ts:32-66`):
      1. Read open review comments (unresolved inline threads; conversation comments/review bodies newer than last Revision summary; write-access authors only). None → comment, PR → `ready-for-human`.
      2. Fetch base + PR branch; local unpushed work → skip with comment. Else reset local branch to pushed, merge base into it on Host; conflict → Revision Handoff.
      3. Clone VM, open sandbox on the PR branch.
      4. **Implementer** (revision prompt): verdict per comment (`fixed`/`declined`/`question`), fix valid ones with tdd, end with `<replies>` block.
      5. Inspect: dirty / missing verdict / `fixed` without commit / unchanged failing head = failed Attempt (fresh budget of 3).
      6. Commits ahead of pushed → Test run; fail → back to 4. No commits → replies only.
      7. Green: push; reply in each inline thread, resolve `fixed` ones; summary comment; PR → `ready-for-human`. VM deleted.
      - Budget spent → nothing pushed/answered, local branch reset to pushed, one comment, PR → `ready-for-human`.
   5. **Record outcome**. Stop loop on `error`, or on any Handoff when `--auto-merge`. Else next iteration. (`loop/afk-loop.ts:223-226`)
4. **Exit**: print one line per outcome, or "No Revision PR or Eligible issue". (`loop/run.ts:56-57`)

No sleep, no polling for new work: run is a single drain of the queue up to the cap.

## 1. Entry points, args, config, preconditions

- Binary: `bin/afk-loop.js` registers `tsx`, imports `loop/cli.ts`, calls `afkLoop(argv)`; thrown error → message + exit code 1 (`bin/afk-loop.js:2-10`). `package.json:7-9` maps `afk-loop` bin.
- Commands: `run [--cap <n>] [--auto-merge] | smoke | build-image`; only `run` takes args (`loop/cli.ts:11-12,26`).
- Host discovery: `git rev-parse --show-toplevel` from cwd, then `<root>/.sandcastle/loop.config.ts` must exist (`loop/host.ts:8-9,33-43`). Config must default-export `defineLoop(...)` result (`loop/cli.ts:18-22`).
- Flags: `--cap` positive int, default 5; `--auto-merge` bool, default false (`loop/run.ts:30-38`, `loop/afk-loop.ts:196`).
- Config (`LoopConfig`, `loop/loop-config.ts:11-19`): `name?`, `repo`, `image{source,cpus,memoryMb,provision,tools?}`, `smokeIssue`, `platforms`, `model?`, `baseBranch?`. Defaults: `name` = repo name lowercased, `model` = `claude-opus-5-5`, `baseBranch` = `main` (`loop/loop-config.ts:35-44`). VM names `<name>-base`, `<name>-issue-<n>`, `<name>-smoke` (`loop/loop-config.ts:42`).
- Env (`loop/host.ts:45-55`): `.sandcastle/.env` (Sandbox env) must exist, have `CLAUDE_CODE_OAUTH_TOKEN`, have no `GH_TOKEN`/`GITHUB_TOKEN`; `.sandcastle/host.env` must exist and set `GH_TOKEN` (loaded into Host process env).
- Tart: `tart --version` works, base VM exists (`loop/host.ts:57-60`). `tart` at `~/.local/bin/tart` or PATH (`loop/tart.ts:11-12`).
- Preflight (`loop/preflight.ts:18-42`): fetch `origin/<base>`; `GLOSSARY.md`, `docs/agents/git-conventions.md`, each platform's `standards` file on `origin/<base>`; labels `ready-for-agent`, `ready-for-human` on GitHub. Missing → one error listing all, nothing started.
- Leftover VMs matching `<name>-issue-<digits>` deleted (`loop/run.ts:45`, `loop/host.ts:62-64`, `loop/loop-config.ts:46-49`).
- Host git always runs with hooks off and fsmonitor off (`loop/host.ts:86-88`); GitHub git ops use `gh auth git-credential` (`loop/host.ts:92`).
- Other commands: `build-image` builds base VM (upgrade Claude Code ≥ 2.1.280, install `mattpocock/skills` plugin v1.3.1, config `provision`, assert `gh` unauthenticated, warm-up Test run, shutdown) (`loop/build-image.ts:14-68`, `loop/skills-plugin.ts:5-20`). `smoke` = end-to-end check, no issue worked (`loop/smoke.ts:11-57`).

## 2. Work selection

Each iteration re-queries GitHub (`loop/afk-loop.ts:219-220`).

**Revision PR first** (`loop/github-tracker.ts:60-66,109-119`, `loop/afk-loop.ts:236-241`):
- open PR, label `ready-for-agent`, not cross-repo, head `issue/<n>-…`, issue `n` open. First 50 by creation.
- Not already revised in this run (`revised` set). Lowest PR number wins.
- `revision` number = count of loop comments on PR + 1 (`loop/review-comments.ts:47-49`).

**Else Eligible issue** (`loop/afk-loop.ts:243-257`, `loop/github-tracker.ts:17-33,121-130,145-147`):
- open issue labelled `ready-for-agent` (PRs filtered out);
- `issue_dependencies_summary.blocked_by` = 0;
- not in `closingIssuesReferences` of any open PR (first 200 PRs);
- no pushed branch starting `issue/<n>-`;
- not already an outcome in this run.
- Sort: `priority:p0` < `priority:p1` < `priority:p2` < unlabelled, then issue number.

**Linked issues** (`loop/linked-issues.ts:3-26`, `loop/github-tracker.ts:40-53`): `#n` / `/issues/n` refs in body, skipping lines under `Parent` / `Blocked by` headings; max 5; each block capped 20,000 chars; comments only from OWNER/COLLABORATOR and not loop-authored; fetch failure silently drops that issue.

## 3. Issue path in detail

### Setup
- `localBranches`: `git worktree prune`; list local `issue/<n>-*`. Leftover = has run marker in `.sandcastle/runs/` and worktree absent or under `.sandcastle/worktrees/` (`loop/sandcastle-agents.ts:35-38,175-179`). Non-leftover → outcome `local-branch`, issue untouched (`loop/afk-loop.ts:260-262`). Leftovers: worktree removed, branch deleted, marker cleared (`loop/sandcastle-agents.ts:181-186`).
- Branch name: `issue/<n>-` + first 4 lowercase alphanumeric words of title minus any `[#n] -` prefix (`loop/afk-loop.ts:449-456`).
- `start` (`loop/sandcastle-agents.ts:188-197`): fetch base from GitHub; `base` = `origin/<base>` commit; `openSandbox`.
- `openSandbox` (`loop/sandcastle-agents.ts:85-120`): write run marker; `createSandbox({branch, baseBranch: refs/remotes/origin/<base>, cwd: repoRoot, sandbox: tartSandbox})`; assert `printenv GH_TOKEN GITHUB_TOKEN` empty; copy Host `user.name`/`user.email` into guest git.
- Tart provider (`loop/tart.ts:134-158`): delete same-named VM, `tart clone <base> <vm>`, boot headless (wait ≤5 min), guest repo at `/Users/admin/workspace`; close = delete VM.

### Agent invocation (all roles)
`runAgent` (`loop/sandcastle-agents.ts:122-135`): hard-reset + clean Host worktree, then `sandbox.run({ agent: claudeCode(loop.model), name, logging: file .sandcastle/logs/<name>.log, prompt, completionSignal: "<promise>COMPLETE</promise>" })`. Log names `issue-<n>-<role>-<k>` (`loop/sandcastle-agents.ts:192-196`). No other flags set by afk-loop; CLI flags, iteration limits, timeouts are Sandcastle 0.12.0 defaults (`package.json:18`) — not in this repo.

### Attempt loop (`spendAttempts`, `loop/afk-loop.ts:299-359`)
State: `lastGreenHead`, `lastFailure{head,log}`, `feedback`, `failures`, `reviewLogs`, `openFindings`, `unfixedFindings`. Loop while `failures < 3` (`loop/loop-rules.ts:3`):

1. `lastGreenHead` unset → `implement(feedback)`; set → `review(feedback)`. Review's findings are read only from the feedback-free review run (`:313-317`).
2. `inspect()` (`loop/sandcastle-agents.ts:150-163`): guest HEAD + `git status --porcelain`; guest `git bundle create HEAD ^seed` → copied out → Host `git fetch` with `fetch.fsckObjects=true`; Host worktree reset to that head; `commitsAhead` = `base..head`; `platforms` = present platforms whose folder appears in `git diff --name-only base...head`.
3. Dirty → fail with "left uncommitted changes" (`:320-323`, `loop/loop-rules.ts:4`).
4. `commitsAhead === 0`: before any green → return `no-commits` (no label change, no comment); after green → fail "restore commits" (`:324-328,361-363`).
5. Head == `lastGreenHead` (Reviewer added nothing) → return reviewed, no re-test (`:330`).
6. Head == last failed head → fail "no new commits, failures still stand" + old log (`:331-334`).
7. Test run (`:336`). No changed platform → counts as passed with empty log (`loop/platforms.ts:50-52`).
8. Fail → record, feedback = filtered log (`:337-341`).
9. Pass: if already had green → return reviewed; else set `lastGreenHead`, clear feedback, next pass is the Reviewer (`:342-345`).

Budget out → `handoff`/`attempt-budget` with last feedback, raw log path, `lastGreenHead` if any (`:347-358`).

### Test run (`loop/test-run.ts:8-44`, `loop/platforms.ts:36-52`)
- For each changed+present platform, in config order: `await platform.steps(sandbox)`, run each step's `command` in guest at `cwd`, 30 min timeout; nonzero exit = failure, then `platform.afterFailure?.()`. All steps run even after a failure.
- Raw output appended to `.sandcastle/logs/<branch>-test-run.log`. Feedback = per-step failure summary, ≤200 lines total, filtered by step's `FailureFormat` (`loop/test-log.ts:1-51`). Timeout → exit code 124 (`loop/tart.ts:14,94-96`).
- Executed by the Host via `tart exec` into the same VM; judged by exit code, not by agent claim.

### Prompts
Shared parts (`loop/prompt-parts.ts`): `<issue>` block + `<linked-issue>` blocks (`:15-22`); `<host-feedback>` "Your last run was rejected. Fix this first" (`:24-34`); glossary rule (`:8`); Sandbox line: macOS VM with `image.tools`, per-platform `agentBuildHint`, "the loop's Test run … decides" (`:48-52`); "Host pushes, opens the PR and updates the issue: this Sandbox has no GitHub access" (`:54-57`); done tail: all committed, clean status, reply `<promise>COMPLETE</promise>` (`:6,64`).

**Implementer** (`loop/implementer-prompt.ts:9-20`), in order:
1. Role: Implementer for issue #n of repo, on branch.
2. Issue (+ linked issues), host feedback if any.
3. Read GLOSSARY.md (follow GLOSSARY-MAP.md if present); follow standards for the folder changed (every platform's file named) and `docs/agents/git-conventions.md`.
4. Invoke `mattpocock-skills:tdd`; per behaviour: failing test first, then code.
5. Build and test in Sandbox per platform hint; no GitHub access.
6. Commit as `[#n] - Imperative summary`.
7. Done = every acceptance criterion has test + code (+ feedback failures fixed), committed, clean; then completion signal.

**Reviewer** (`loop/reviewer-prompt.ts:25-54`). Standards = text of changed platforms' standards files as on base, pasted in `<coding-standards>` (`loop/sandcastle-agents.ts:205-207`); none changed → "None apply".
First run:
1. Invoke `mattpocock-skills:code-review`: fixed point `base`, diff `git diff base...HEAD`, Spec = issue, Standards = block.
2. Invoke `mattpocock-skills:codebase-design`: deletion test on each added/reshaped module; record shallow modules, hypothetical seams, tests reaching past an interface as Design findings.
3. Fix every Spec/Standards/Design finding; leave unfixed only those judged wrong or reaching beyond the diff.
4. List unfixed with reasons in `<unfixed-findings>`.
5. Open = maintainer must decide; settled by issue or belonging to later issue = listed, not open.
6. End with `<open-findings>N</open-findings>`.
7. Glossary, git-conventions, Sandbox limits, commit format, done tail.
Re-run after failed Test run: "review is done… Fix only what <host-feedback> reports" (`:27`).
Parsing: last `<open-findings>` count ≠ "0" (incl. absent) → open (`:16-19`); last `<unfixed-findings>` block → PR body (`:21-23`).

**Drafter** (`loop/drafter-prompt.ts:17-34`):
1. Role; issue; `<test-run>` = Verified line.
2. Invoke `mattpocock-skills:pr`, draft body for `git diff base...HEAD`.
3. Start at `## Summary`; other issues as `Refs #n`; Host adds `Closes #n.` above, findings + Test run below.
4. Evidence: After = `<test-run>`; quote only output of commands run in Sandbox.
5. Branch stays at tested commit; reply is the only output.
6. Draft between `<pr-body>` tags, then completion signal.
Host: up to 2 runs, errors swallowed (`loop/afk-loop.ts:198,291-297`); Host worktree reset to pre-Drafter HEAD afterwards (`loop/sandcastle-agents.ts:140-149`).

**Revision Implementer** (`loop/revision-prompt.ts:25-60`):
1. Role: Implementer revising PR #p for issue #n; issue; `<review-comments>` (`<comment id="Ck" path line>` + diff hunk + `<said by>` per message); host feedback.
2. Glossary, standards by folder, git-conventions.
3. Verdict for every comment before editing. Valid iff, in order: still applies; agrees with issue/standards/GLOSSARY; fix belongs to this PR's change and stays outside build config and loop tooling (manifests, Xcode project files, scripts, `.github/`, `.sandcastle/`).
4. Verdicts `fixed` / `declined` (name check + evidence) / `question`; partial → fix what's fixable, decline/question the rest.
5. Judge each comment on its own.
6. Invoke `mattpocock-skills:tdd`; behaviour-changing comment gets failing test first.
7. Sandbox limits (Host pushes, posts replies, resolves fixed threads); commit format.
8. End with `<replies>` block, one line `Ck | verdict | reply` per comment, then completion signal.

### After the Attempt loop
- Reviewed → Drafter → `session.close()`: VM deleted, marker cleared, empty branch deleted (`loop/afk-loop.ts:278-289`, `loop/sandcastle-agents.ts:215-219`).
- `openPullRequest` (`loop/afk-loop.ts:369-386`): `git push` branch; `gh pr create --base <base> --label ready-for-human`; title `[#n] - <title sans prefix>`; body = `Closes #n.` / draft with closing keywords rewritten to `Refs` (`:365-367`) / "Implemented by…" / "Reviewed by… logs… " + all-fixed or unfixed list / Verified line (`loop/platforms.ts:54-57`). Then remove `ready-for-agent` from issue (no `ready-for-human` added on the issue here).
- Auto-merge (`loop/afk-loop.ts:269-276`, `loop/github-tracker.ts:132-193`): only if `platforms.length > 0 && !openFindings`. Poll `mergeable` while `UNKNOWN` (2 s × 30). `CONFLICTING` → Handoff `merge-conflict` (issue → `ready-for-human`, comment with PR link; PR stays open). Not `MERGEABLE` → throws. `gh pr merge --merge`; poll issue state while `OPEN` (2 s × 30); still open → throws.
- Handoff, budget spent (`loop/afk-loop.ts:388-418`): issue `ready-for-agent` → `ready-for-human`; if branch has commits: push, PR `[#n] - Handoff: …` with `Refs #n.`, last feedback fenced (≤60,000 chars, `loop/loop-rules.ts:6-13`), requeue steps; issue comment with PR link or, on push/PR failure or no commits, the details + where the work is. Requeue steps: close PR, delete remote branch, remove local branch + worktree, relabel `ready-for-agent` (`:439-447`).

## 4. Revision path in detail

- Comments (`loop/review-comments.ts:26-68`, `loop/github-tracker.ts:70-78,157-164`): write access = `OWNER`/`COLLABORATOR`. Inline: unresolved threads whose first write-access comment is not the loop's; replies included. Conversation: PR comments + review bodies, non-empty, non-loop, newer than last `<!-- afk-loop:revision-summary -->` comment. Numbered `C1…` (`loop/revision.ts:41`).
- None → loop comment + PR relabel → outcome `no-review-comments` (not counted toward cap) (`loop/revision.ts:42-45`).
- `startRevision` (`loop/sandcastle-agents.ts:223-264`): prune worktrees; fetch base + branch; local branch exists, not leftover, and has unpushed commits or a worktree outside `.sandcastle/worktrees/` → `hand-work` → comment, PR → `ready-for-human`, outcome `local-branch` (`loop/revision.ts:48-51`). Else remove loop worktree, set local branch = pushed; merge base on Host without checkout (`merge-tree` + `commit-tree`, message `[#n] - Merge <base> into <branch>`; skipped if base already ancestor) (`:58-72`). Conflicts → Revision Handoff listing files. Then `openSandbox` with same VM name scheme.
- Attempts (`loop/revision.ts:82-121`), own budget of 3: dirty → fail; any comment without parseable verdict → fail with template (`loop/revision-replies.ts:12-34`); `fixed` verdict but nothing to push → fail (`loop/revision.ts:30,104-108`); `commitsAhead === 0` vs pushed → answered, no Test run; unchanged failing head → fail; Test run pass → answered with head; fail → feedback.
- Answered (`loop/revision.ts:62-65,68-80,123-145`): push if there is a head; reply `**verdict**: text` in each inline thread (prefixed `<!-- afk-loop -->`), resolve `fixed`; summary comment (marker, `Revision k: x fixed, y declined, z question`, pushed head or nothing to push, answers to conversation comments, log path); PR `ready-for-agent` → `ready-for-human`; VM closed.
- Handoff / thrown error: `session.discard()` = VM + worktree removed, local branch reset to pushed; comment "Nothing was pushed and no comment was answered" (`loop/revision.ts:76-79,152-162`, `loop/sandcastle-agents.ts:258-261`). No Reviewer, no Drafter in a Revision.

## 5. Loop control

- Iteration ends when `work`/`revise` returns an Outcome; any throw becomes `error` outcome (`loop/afk-loop.ts:223`).
- Loop ends on (`loop/afk-loop.ts:218-227`):
  - worked count ≥ cap. `local-branch` and `no-review-comments` outcomes do not count; `error`, `no-commits`, handoffs do.
  - no Revision PR and no Eligible issue.
  - `error` outcome (always).
  - `handoff` or `revision-handoff` when `--auto-merge`.
- Retry: only the Attempt budget (3 failed Attempts per issue, shared Implementer+Reviewer; fresh 3 per Revision). Drafter: 2 tries. No retry of a failed issue within a run (issue is `seen`; PR is in `revised`).
- Sleep/backoff: none between iterations. Polls only: VM boot (1 s, ≤5 min, `loop/tart.ts:58-69`), mergeable / issue-closed (2 s × 30, `loop/github-tracker.ts:132-141`).
- Completion signal `<promise>COMPLETE</promise>` is passed to Sandcastle (`loop/sandcastle-agents.ts:132`); the Host itself never checks for it in `run` (only `smoke` does, `loop/smoke.ts:41`). Host judges by git state + Test run. (inferred from absence in `afk-loop.ts`/`revision.ts`)
- Exit code: an `error` outcome is printed, process still exits 0; only precondition/usage throws give exit 1 (inferred: `loop/run.ts:56-57`, `bin/afk-loop.js:6-10`).
- State carried between iterations (in-process only): `outcomes`, `revised` (`loop/afk-loop.ts:215-217`). Across runs: GitHub labels/PRs/branches, local branches, `.sandcastle/runs/` markers, `.sandcastle/logs/`, leftover VMs.

## 6. Human gates

- Queue entry: human labels issue `ready-for-agent` (`loop/afk-loop.ts:246`); blockers must be closed.
- Every PR lands labelled `ready-for-human`; without `--auto-merge` a human merges (`loop/afk-loop.ts:382`, `README.md:74`).
- Open findings → never auto-merged, human decides (`loop/afk-loop.ts:269-270`, `loop/reviewer-prompt.ts:35`).
- No-platform branch (no Test run) → never auto-merged (`loop/afk-loop.ts:269`).
- Handoffs (budget, merge conflict) → human; requeue is manual (`loop/afk-loop.ts:439-447`).
- Revision: human comments on PR and relabels PR `ready-for-agent`; `question`/`declined` replies need human follow-up (`README.md:107`, `loop/revision.ts:126-127`).
- Local hand work on an issue branch → loop won't touch it (`loop/afk-loop.ts:262`, `loop/revision.ts:48-51`).
- Setup: env files, `build-image`, creating labels ("the loop creates nothing in the repo", `README.md:55`).
- No CI gate: loop reads no GitHub checks; `mergeable` only (`loop/github-tracker.ts:186-188`).

## 7. What a consuming repo supplies

- `.sandcastle/package.json` + lockfile depending on `afk-loop` (git dep, pinned by lockfile commit) (`README.md:11`, `docs/adr/0003-git-dependency.md:11-17`).
- `.sandcastle/loop.config.ts`: `defineLoop({ name, repo, image, smokeIssue, platforms, model?, baseBranch? })` (`loop/loop-config.ts:11-19`).
- Per `Platform` (`loop/platforms.ts:12-21`): `name`, `folder`, `standards` path, `agentBuildHint` (prompt text), `verified` (PR text), `presentWhen?`, `steps(sandbox)` → `{name,cwd,command,format}[]`, `afterFailure?(sandbox, exitCode)`. Steps are project code (`docs/adr/0004-test-run-steps-are-project-code.md`).
- Helpers exported for config: `check`, `lines`, `xcodeFailures`, `gradleFailures`, `timedOutExitCode`, `runSteps`, `verifiedLine`, prompt builders (`index.ts:1-10`).
- `.sandcastle/.env`, `.sandcastle/host.env`.
- On base branch: `GLOSSARY.md`, optional `GLOSSARY-MAP.md`, `docs/agents/git-conventions.md`, platform standards files.
- Labels: `ready-for-agent`, `ready-for-human`; optional `priority:p0|p1|p2` (`loop/afk-loop.ts:197`); GitHub issue dependencies for blockers.
- Conventions imposed, not checked: branch `issue/<n>-<slug>`, title `[#n] - Summary`, `Closes #n.` (`README.md:57`).
- Not configurable: prompts, skills plugin + version, attempt budget, label names, draft retries (constants in `loop/`). No hook scripts.

## README vs code

Code wins. Mostly agree; differences:

1. Revision order: README "oldest first" (`README.md:109`); code picks lowest PR number among first 50 open by creation (`loop/afk-loop.ts:238`, `loop/github-tracker.ts:62`). Same in practice.
2. Revision prompt says a commit touching build config/loop tooling "hands the whole Revision off to the maintainer" (`loop/revision-prompt.ts:46`); no code enforces it (`loop/revision.ts` has only `merge-conflict` and `attempt-budget` handoffs). ADR 2 says the Diff guard is gone (`docs/adr/0002-tart-vm-sandbox.md:51`). Prompt-only rule.
3. `no-commits` outcome undocumented: Implementer finishes clean with zero commits on first run → iteration ends, no label change, no comment, counts toward cap; issue stays `ready-for-agent` and is re-picked next run (`loop/afk-loop.ts:325`).
4. README "Handoff: the issue moves … to `ready-for-human`" (`README.md:89`) is Handoff only; on a normal PR the issue just loses `ready-for-agent`, only the PR gets `ready-for-human` (`loop/afk-loop.ts:382-384`). Not contradictory, easy to misread.
5. README silent: `error` outcome stops the run in any mode and exits 0; `local-branch`/`no-review-comments` don't spend cap (`loop/afk-loop.ts:216,226`).
6. README "Leftover … deleted at the next loop start" (`README.md:88`) is VMs only; leftover local branch/worktree is discarded when its issue is next picked (`loop/afk-loop.ts:263`).
7. GLOSSARY says clean merge "into `main`" (`GLOSSARY.md:49`); code uses configurable `baseBranch`.

## Secondary context: how DailyQuest consumes it

Not afk-loop source. From DailyQuest commit `0aaea6f` on `issue/287-loop-09-dailyquest-takes` (not on `origin/main`; main still vendors `.sandcastle/afk-loop/`).

- Dependency: `.sandcastle/package.json` → `"afk-loop": "git+https://github.com/knn90/afk-loop.git"`.
- Pin: `.sandcastle/package-lock.json` resolves `afk-loop` to `ae9016c28a8f350a36e95beff508895e6dbb8d7a`. That is 2 commits behind the SHA read here; only loop-code diff is PR-body sentence order (`loop/afk-loop.ts:378`). Steps identical.
- Commit removes vendored `.sandcastle/afk-loop/` (61 files, −5703 lines) and `GLOSSARY-MAP.md`.
- `.sandcastle/loop.config.ts`:
  - `name: "dailyquest"`, `repo: "knn90/DailyQuest"`, `smokeIssue: 171`.
  - `image`: `ghcr.io/cirruslabs/macos-tahoe-xcode:26.4`, 6 CPU, 8192 MB, provision `xcodebuild -version`, tools "Xcode and the Android SDK".
  - `model`, `baseBranch` not set → `claude-opus-5-5`, `main`.
  - Platform `ios`: folder `ios`, standards `docs/agents/coding-standards-ios.md`; steps = `xcodebuild test` per Swift package under `ios/Packages`, `ios/Features` (found at run time), then `xcodebuild build -workspace DailyQuest.xcworkspace`, iPhone 17 simulator, `xcodeFailures`; `afterFailure` kills `xcodebuild`.
  - Platform `android`: folder `android`, standards `docs/agents/coding-standards-android.md`, `presentWhen: "android/gradlew"`; one step `./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug`, `gradleFailures`; `afterFailure` kills Gradle/Kotlin daemons on timeout.
- Env examples: `.env` = `CLAUDE_CODE_OAUTH_TOKEN` (from `claude setup-token`); `host.env` = `GH_TOKEN`, fine-grained PAT for knn90/DailyQuest (Issues, PRs, Contents rw).
- `.sandcastle/.gitignore`: `.env`, `host.env`, `logs/`, `worktrees/`, `node_modules/`, `runs/`.
- `docs/agents/git-conventions.md`: only the maintainer merges, except the loop under `--auto-merge`, merge commits.
- No overrides of prompts or loop rules (none possible).

## Open questions

- What Sandcastle's `sandbox.run` does per call: Claude Code CLI flags, permission mode, max iterations, idle timeout, how `completionSignal` ends a run. Lives in `@ai-hero/sandcastle` 0.12.0, not in afk-loop; not read.
- Where Sandcastle puts the Host worktree. `.sandcastle/worktrees/` assumed by `loop/sandcastle-agents.ts:18` (inferred).
- Whether the agent emitting no completion signal changes anything for the Host (see §5; appears not).
- `issue_dependencies_summary.blocked_by` semantics (open blockers only?) is GitHub API behaviour, not verified here (`loop/github-tracker.ts:31`).
- Revision build-config rule (README-vs-code item 2): intended to be enforced or prompt-only?
- `no-commits` (item 3): intended silent requeue, or missing Handoff?
- Test files (`loop/*.test.ts`) not read; behaviours they pin beyond the code above not captured.
