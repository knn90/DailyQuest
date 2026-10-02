# AFK Loop

The Sandcastle loop that takes `ready-for-agent` issues, has Docker agents implement and review them, tests the result on the Mac host, and hands back a PR; then takes that PR's review comments and revises it. The tooling is being built under #169; terms here are settled ahead of the code.

## Language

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
The Docker agent that writes the tests and code for one Eligible issue, and that judges and works the comments of a Revision.

**Reviewer**:
The Docker agent that reviews the Implementer's branch against the issue and coding standards, and fixes what it finds.

**Host test run**:
The full test suite (every package plus the app build) run by the Mac host against the issue's worktree.
_Avoid_: CI, build

**Attempt**:
One agent run followed by its Host test run.

**Attempt budget**:
The 3 failed Attempts an issue may spend, shared by Implementer and Reviewer. Each Revision gets its own 3. A dirty worktree after an agent run counts as a failure. The Implementer's green Attempt and a Reviewer run with no new commits spend none.
_Avoid_: retries, max tries

**Diff guard**:
The check that stops a branch touching build configuration or loop tooling from being run on the host.

**Handoff**:
Returning an issue, or a Revision PR, to the maintainer as `ready-for-human` when the Attempt budget runs out or the Diff guard trips; for a Revision PR, also when `main` no longer merges cleanly.
_Avoid_: failure, abort

**Leftover**:
A local worktree and branch from an interrupted run that was never pushed; discarded, and the issue redone.
