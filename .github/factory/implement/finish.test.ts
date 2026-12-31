import assert from "node:assert/strict";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh } from "../shared/fake-gh.js";

const script = new URL("./finish.ts", import.meta.url);
const runUrl = "https://github.com/knn90/DailyQuest/actions/runs/9";

const finish = (jobStatus: string, reason?: string) => {
  const output = mkdtempSync(join(tmpdir(), "finish-"));
  if (reason) writeFileSync(join(output, "failure_reason.txt"), reason);
  const gh = fakeGh();
  gh.run(script, { ISSUE_NUMBER: "12", JOB_STATUS: jobStatus, RUN_URL: runUrl, OUTPUT_DIR: output });
  return gh.calls();
};

const blockedComment = (calls: string[][]) => {
  assert.deepEqual(calls[0], ["issue", "edit", "12", "--remove-label", "agent:in-progress,agent:implement", "--add-label", "agent:blocked"]);
  assert.deepEqual(calls[1]?.slice(0, 4), ["issue", "comment", "12", "--body"]);
  assert.equal(calls.length, 2);
  const comment = calls[1]?.[4] ?? "";
  assert.match(comment, new RegExp(runUrl));
  assert.match(comment, /Re-add `agent:implement` to retry/);
  assert.match(comment, /<!-- factory:status -->/);
  return comment;
};

describe("finish", () => {
  test("takes agent:in-progress off a built issue and nothing else", () => {
    assert.deepEqual(finish("success"), [["issue", "edit", "12", "--remove-label", "agent:in-progress"]]);
  });

  test("blocks a failed run with the reason a step wrote", () => {
    const comment = blockedComment(finish("failure", "agent changed .github/, which the Factory never pushes: .github/workflows/test.yml"));

    assert.match(comment, /agent changed \.github\/.*test\.yml/);
  });

  test("blocks a failed run that wrote no reason, pointing at the log", () => {
    assert.match(blockedComment(finish("failure")), /no reason recorded; see the run log/);
  });

  test("blocks a cancelled run", () => {
    assert.match(blockedComment(finish("cancelled")), /Cancelled/);
  });
});
