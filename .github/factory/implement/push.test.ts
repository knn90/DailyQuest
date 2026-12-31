import assert from "node:assert/strict";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { agentRef } from "../shared/git.js";
import { baseRepo, gitRepo, runScript } from "../shared/test-repo.js";

const script = new URL("./push.ts", import.meta.url);
const branch = "agent/issue-12-rename-the-chip";

const setUp = () => {
  const local = baseRepo();
  const remote = gitRepo(mkdtempSync(join(tmpdir(), "remote-")));
  remote.git("init", "-q", "--bare");
  local.git("push", "-q", remote.dir, "main");
  local.git("checkout", "-qb", "work");
  const head = local.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
  local.git("update-ref", agentRef, head);
  const push = (to = branch, lease = "") =>
    runScript(script, local.dir, {
      BRANCH: to,
      ISSUE_NUMBER: "12",
      LEASE: lease,
      GH_REPO: "knn90/DailyQuest",
      GIT_CONFIG_COUNT: "1",
      GIT_CONFIG_KEY_0: `url.${remote.dir}.insteadOf`,
      GIT_CONFIG_VALUE_0: "https://github.com/knn90/DailyQuest.git",
    });
  const remoteHead = (name = branch) => remote.git("for-each-ref", "--format=%(objectname)", `refs/heads/${name}`);
  return { local, remote, head, push, remoteHead };
};

describe("push", () => {
  test("pushes the checked commits to a new agent branch", () => {
    const { push, head, remoteHead } = setUp();

    assert.equal(push().status, 0);
    assert.equal(remoteHead(), head);
  });

  test("rewrites the agent branch a failed run left behind", () => {
    const { local, remote, push, head, remoteHead } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);

    assert.equal(push(branch, local.base).status, 0);
    assert.equal(remoteHead(), head);
  });

  test("leaves the agent branch alone if someone pushed to it since the run started", () => {
    const { local, remote, push, remoteHead } = setUp();
    local.git("push", "-q", remote.dir, `${local.base}:refs/heads/${branch}`);
    const { status, reason } = push(branch, "");

    assert.equal(status, 1);
    assert.match(reason, /changed since the run started/);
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
