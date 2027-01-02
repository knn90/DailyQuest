import assert from "node:assert/strict";
import { existsSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh } from "../shared/fake-gh.js";

const script = new URL("./open-pr.ts", import.meta.url);
const prUrl = "https://github.com/knn90/DailyQuest/pull/31";
const agentBody = "## Summary\n\nRenamed.\n\n## Evidence\n\n- **Before:** red\n  **After:** green\n\n## Merge Danger\n\n**Door:** two-way\n\n**UI change:** no\n\n**Blast Radius:** Today";

const openPr = (body?: string) => {
  const output = mkdtempSync(join(tmpdir(), "open-pr-"));
  const agentOutput = mkdtempSync(join(tmpdir(), "agent-output-"));
  writeFileSync(join(output, "issue.json"), JSON.stringify({ title: "Rename the chip", text: "# Rename the chip" }));
  writeFileSync(join(agentOutput, "issue.json"), JSON.stringify({ title: "Agent's own title", text: "" }));
  if (body !== undefined) writeFileSync(join(agentOutput, "pr-body.md"), body);
  const gh = fakeGh([{ args: ["pr", "create"], stdout: `${prUrl}\n` }]);
  let failed = false;
  try {
    gh.run(script, {
      ISSUE_NUMBER: "12",
      BRANCH: "agent/issue-12-rename-the-chip",
      BASE_BRANCH: "main",
      OUTPUT_DIR: output,
      AGENT_OUTPUT: agentOutput,
    });
  } catch {
    failed = true;
  }
  const calls = gh.calls();
  const bodyFile = calls[0]?.[calls[0].indexOf("--body-file") + 1];
  const reasonFile = join(output, "failure_reason.txt");
  return {
    failed,
    calls,
    prBody: bodyFile && existsSync(bodyFile) ? readFileSync(bodyFile, "utf8") : "",
    reason: existsSync(reasonFile) ? readFileSync(reasonFile, "utf8") : "",
  };
};

describe("open-pr", () => {
  test("opens a draft PR titled from the label-time snapshot, whose body opens with Closes #n, then the agent's body", () => {
    const { calls, prBody } = openPr(agentBody);

    assert.deepEqual(calls[0]?.slice(0, 10), [
      "pr", "create", "--draft", "--base", "main", "--head", "agent/issue-12-rename-the-chip", "--title", "[#12] - Rename the chip", "--body-file",
    ]);
    assert.equal(prBody, `Closes #12.\n\n${agentBody}\n`);
  });

  test("asks for review on the new PR through the labels API, which needs no Projects access", () => {
    assert.deepEqual(openPr(agentBody).calls[1], ["api", "--method", "POST", "repos/{owner}/{repo}/issues/31/labels", "-f", "labels[]=agent:review"]);
  });

  test("fails without a PR when the agent wrote no body", () => {
    for (const body of [undefined, " \n"]) {
      const { failed, calls, reason } = openPr(body);

      assert.equal(failed, true);
      assert.deepEqual(calls, []);
      assert.match(reason, /no PR body/);
    }
  });
});
