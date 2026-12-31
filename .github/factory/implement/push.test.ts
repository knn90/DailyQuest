import assert from "node:assert/strict";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { agentRef } from "../shared/git.js";
import { baseRepo, gitRepo, runScript } from "../shared/git-repo.js";

const script = new URL("./push.ts", import.meta.url);
const branch = "agent/issue-12-rename-the-chip";

const setUp = () => {
  const local = baseRepo();
  const remote = gitRepo(mkdtempSync(join(tmpdir(), "remote-")));
  remote.git("init", "-q", "--bare");
  local.git("push", "-q", remote.dir, "main");
  const head = local.commit({ "ios/Chip.swift": "struct Chip {}\n" }, "[#12] - Rename the chip");
  local.git("update-ref", agentRef, head);
  const push = (to = branch) => runScript(script, local.dir, { BRANCH: to, ISSUE_NUMBER: "12", PUSH_URL: remote.dir });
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
    local.git("push", "-q", remote.dir, `main:refs/heads/${branch}`);

    assert.equal(push().status, 0);
    assert.equal(remoteHead(), head);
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
