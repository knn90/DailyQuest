# AFK Loop

The Sandcastle loop that takes `ready-for-agent` issues, has agents implement, review and test them in a Sandbox, and hands back a PR; then takes that PR's review comments and revises it.

## Language

**Host**:
The machine the loop script runs on. It holds the GitHub token and does every push, PR, label and comment.
_Avoid_: orchestrator, the Mac

**Sandbox**:
The macOS VM an issue's agents and Test runs execute in. One per issue, with no GitHub token.
_Avoid_: container, VM image

**Eligible issue**:
An open `ready-for-agent` issue with no open blocker, no linked open PR and no pushed `issue/<n>-*` branch.
_Avoid_: candidate, ticket, task

**Revision**:
An Implementer pass on an open loop PR, driven by its open review comments.
_Avoid_: rework, follow-up

**Revision PR**:
An open loop PR labelled `ready-for-agent`. The same PR before and after its Revision; no new PR is opened.
_Avoid_: follow-up PR

**Implementer**:
The Sandbox agent that writes the tests and code for one Eligible issue, and that judges and works the comments of a Revision.

**Reviewer**:
The Sandbox agent that reviews the Implementer's branch against the issue and coding standards, and fixes what it finds.

**Test run**:
The full test suite (every package plus the app build) the loop executes in the issue's Sandbox, judged by its exit code.
_Avoid_: Host test run, CI, build

**Attempt**:
One agent run followed by its Test run.

**Attempt budget**:
The 3 failed Attempts an issue may spend, shared by Implementer and Reviewer. Each Revision gets its own 3. Uncommitted changes in the Sandbox after an agent run count as a failure. The Implementer's green Attempt and a Reviewer run with no new commits spend none.
_Avoid_: retries, max tries

**Diff guard**:
The check that stops a branch touching build configuration or loop tooling from getting a Test run.

**Handoff**:
Returning an issue, or a Revision PR, to the maintainer as `ready-for-human` when the Attempt budget runs out or the Diff guard trips; for a Revision PR, also when `main` no longer merges cleanly.
_Avoid_: failure, abort

**Leftover**:
A local worktree and branch, or a Sandbox, from an interrupted run that was never pushed; discarded, and the issue redone.
