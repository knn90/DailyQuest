import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh } from "../shared/fake-gh.js";

const script = new URL("./finish.ts", import.meta.url);
const runUrl = "https://github.com/knn90/DailyQuest/actions/runs/9";

const finish = (results: string, reasons: Record<string, string> = {}) => {
  const output = mkdtempSync(join(tmpdir(), "finish-"));
  for (const [job, reason] of Object.entries(reasons)) {
    mkdirSync(join(output, job));
    writeFileSync(join(output, job, "failure_reason.txt"), reason);
  }
  const gh = fakeGh();
  gh.run(script, { ISSUE_NUMBER: "12", RESULTS: results, RUN_URL: runUrl, OUTPUT_DIR: output });
  return gh.calls();
};

const unlock = ["api", "--method", "DELETE", "repos/{owner}/{repo}/issues/12/lock"];

const blockedComment = (calls: string[][]) => {
  assert.deepEqual(calls.pop(), unlock);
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
  test("takes agent:in-progress off a built issue and unlocks it, nothing else", () => {
    assert.deepEqual(finish("success success success"), [["issue", "edit", "12", "--remove-label", "agent:in-progress"], unlock]);
  });

  test("blocks a failed run with the reason a job wrote", () => {
    const comment = blockedComment(finish("success success failure", { "publish-output": "agent changed protected paths, which the Factory never pushes: CLAUDE.md" }));

    assert.match(comment, /Build failed: `agent changed protected paths.*CLAUDE\.md`/);
  });

  test("quotes a reason the agent could have written, so it can't mention, link or format", () => {
    const comment = blockedComment(finish("success failure skipped", { "build-output": `see \`x\`\n\n@someone [run](https://evil.example) ${"a".repeat(600)}` }));

    assert.match(comment, /^Build failed: `see 'x' @someone \[run\]\(https:\/\/evil\.example\) a+…`$/m);
    assert.ok(comment.split("\n")[0]!.length < 520);
  });

  test("blocks a failed build, whose later jobs were skipped", () => {
    assert.match(blockedComment(finish("success failure skipped", { "build-output": "agent finished with no commits on the branch" })), /no commits/);
  });

  test("blocks a run whose start crashed", () => {
    assert.match(blockedComment(finish("failure skipped skipped")), /no reason recorded; see the run log/);
  });

  test("blocks a cancelled run", () => {
    assert.match(blockedComment(finish("success cancelled skipped")), /Cancelled/);
  });
});
