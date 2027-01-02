import assert from "node:assert/strict";
import { chmodSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh } from "../shared/fake-gh.js";
import { agentRef } from "../shared/git.js";
import { baseRepo, gitRepo, runScript } from "../shared/test-repo.js";

const script = new URL("./push.ts", import.meta.url);
const branch = "agent/issue-12-rename-the-chip";

const setUp = (openPullRequests: unknown[] = []) => {
  const local = baseRepo();
  const remote = gitRepo(mkdtempSync(join(tmpdir(), "remote-")));
  remote.git("init", "-q", "--bare");
  local.git("push", "-q", remote.dir, "main");
  local.git("checkout", "-qb", "work");
  const head = local.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
  local.git("update-ref", agentRef, head);
  const gh = fakeGh([{ args: ["pr", "list", "--head", branch], stdout: JSON.stringify(openPullRequests) }]);
  const push = (to = branch, lease = "") =>
    runScript(script, local.dir, {
      BRANCH: to,
      ISSUE_NUMBER: "12",
      LEASE: lease,
      GH_REPO: "knn90/DailyQuest",
      PATH: gh.path,
      GIT_CONFIG_COUNT: "1",
      GIT_CONFIG_KEY_0: `url.${remote.dir}.insteadOf`,
      GIT_CONFIG_VALUE_0: "https://github.com/knn90/DailyQuest.git",
    });
  const remoteHead = (name = branch) => remote.git("for-each-ref", "--format=%(objectname)", `refs/heads/${name}`);
  const preReceive = (script: string) => {
    const hook = join(remote.dir, "hooks", "pre-receive");
    writeFileSync(hook, `#!/bin/sh\n${script}`);
    chmodSync(hook, 0o755);
  };
  const rejectRewrites = () =>
    preReceive(`zero=0000000000000000000000000000000000000000
while read old new ref; do
  if [ "$old" != "$zero" ] && [ "$new" != "$zero" ]; then
    echo "refusing to allow a GitHub App to create or update workflow without workflows permission" >&2
    exit 1
  fi
done
`);
  return { local, remote, head, push, remoteHead, preReceive, rejectRewrites };
};

describe("push", () => {
  test("pushes the checked commits to a new agent branch", () => {
    const { push, head, remoteHead } = setUp();

    assert.equal(push().status, 0);
    assert.equal(remoteHead(), head);
  });

  test("replaces the agent branch a failed run left behind instead of rewriting it", () => {
    const { local, remote, push, head, remoteHead, rejectRewrites } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    rejectRewrites();

    assert.equal(push(branch, local.base).status, 0);
    assert.equal(remoteHead(), head);
  });

  test("leaves an agent branch alone that appeared since the run started", () => {
    const { local, remote, push, remoteHead } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    const { status, reason } = push(branch, "");

    assert.equal(status, 1);
    assert.match(reason, /changed since the run started/);
    assert.equal(remoteHead(), local.base);
  });

  test("leaves a left-behind agent branch alone that moved since the run started", () => {
    const { local, remote, push, remoteHead } = setUp();
    const moved = local.commit({ "ios/Other.swift": "struct Other {}\n" }, "[#12] - Someone else");
    local.git("push", "-q", remote.dir, `${moved}:refs/heads/${branch}`);
    const { status, reason } = push(branch, local.base);

    assert.equal(status, 1);
    assert.match(reason, /changed since the run started/);
    assert.equal(remoteHead(), moved);
  });

  test("reports GitHub's reason when it refuses the push", () => {
    const { push, preReceive, remoteHead } = setUp();
    preReceive("echo 'GH013: Repository rule violations found' >&2\nexit 1\n");
    const { status, reason } = push();

    assert.equal(status, 1);
    assert.match(reason, /GH013: Repository rule violations found/);
    assert.doesNotMatch(reason, /changed since the run started/);
    assert.equal(remoteHead(), "");
  });

  test("says the left-behind agent branch is gone when GitHub refuses the fresh push", () => {
    const { local, remote, push, preReceive, remoteHead } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    preReceive(`zero=0000000000000000000000000000000000000000
while read old new ref; do
  if [ "$old" = "$zero" ]; then echo "GH013: Repository rule violations found" >&2; exit 1; fi
done
`);
    const { status, reason } = push(branch, local.base);

    assert.equal(status, 1);
    assert.match(reason, /previous agent branch was deleted/);
    assert.match(reason, /GH013: Repository rule violations found/);
    assert.equal(remoteHead(), "");
  });

  test("keeps the left-behind agent branch and reports GitHub's reason when it refuses the delete", () => {
    const { local, remote, push, preReceive, remoteHead } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    preReceive(`zero=0000000000000000000000000000000000000000
while read old new ref; do
  if [ "$new" = "$zero" ]; then echo "GH013: Cannot delete this branch" >&2; exit 1; fi
done
`);
    const { status, reason } = push(branch, local.base);

    assert.equal(status, 1);
    assert.match(reason, /GH013: Cannot delete this branch/);
    assert.doesNotMatch(reason, /changed since the run started|previous agent branch was deleted/);
    assert.equal(remoteHead(), local.base);
  });

  test("pushes a fresh agent branch when the left-behind one is already gone, saying so", () => {
    const { local, push, head, remoteHead } = setUp();
    const { status, stdout } = push(branch, local.base);

    assert.equal(status, 0);
    assert.match(stdout, /was already gone/);
    assert.equal(remoteHead(), head);
  });

  test("keeps the left-behind agent branch when a PR was opened on it meanwhile, as deleting would close that PR", () => {
    const { local, remote, push, remoteHead } = setUp([{ number: 40, isCrossRepository: false }, { number: 41, isCrossRepository: true }]);
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    const { status, reason } = push(branch, local.base);

    assert.equal(status, 1);
    assert.match(reason, /open PR #40/);
    assert.doesNotMatch(reason, /#41/);
    assert.equal(remoteHead(), local.base);
  });

  for (const target of ["main", "issue/12-rename-the-chip", "agent/issue-13-rename-the-chip", "agent/issue-12-", "agent/issue-12-Rename"]) {
    test(`refuses to push to ${target}`, () => {
      const { local, push, remoteHead } = setUp();
      const { status, reason } = push(target);

      assert.equal(status, 1);
      assert.match(reason, /not this issue's agent branch/);
      assert.equal(remoteHead(target), target === "main" ? local.base : "");
    });
  }
});
