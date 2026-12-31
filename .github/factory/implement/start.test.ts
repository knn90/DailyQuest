import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh, type Reply } from "../shared/fake-gh.js";

const script = new URL("./start.ts", import.meta.url);
const runUrl = "https://github.com/knn90/DailyQuest/actions/runs/9";
const readyBody = "## What to build\n\nA chip.\n\n## Acceptance criteria\n\n- [ ] The chip shows";

const pages = <T>(items: T[]) => [items.slice(0, 1), items.slice(1)];

const issue = (overrides: { body?: string; subIssues?: unknown[]; blockers?: unknown[]; pullRequests?: unknown[] } = {}): Reply[] => [
  { args: ["issue", "view", "12"], stdout: JSON.stringify({ title: "Rename the chip", body: overrides.body ?? readyBody }) },
  { args: ["api", "--paginate", "--slurp", "repos/{owner}/{repo}/issues/12/sub_issues"], stdout: JSON.stringify([overrides.subIssues ?? []]) },
  { args: ["api", "--paginate", "--slurp", "repos/{owner}/{repo}/issues/12/dependencies/blocked_by"], stdout: JSON.stringify(pages(overrides.blockers ?? [])) },
  { args: ["pr", "list"], stdout: JSON.stringify(overrides.pullRequests ?? []) },
];

const start = (given: Reply[]) => {
  const gh = fakeGh(given);
  const output = join(mkdtempSync(join(tmpdir(), "start-")), "output");
  writeFileSync(output, "");
  gh.run(script, { ISSUE_NUMBER: "12", ISSUE_TITLE: "Rename the chip: Today's label!", RUN_URL: runUrl, GITHUB_OUTPUT: output });
  const writes = gh.calls().filter((args) => args[0] === "issue" && args[1] !== "view");
  return { writes, output: readFileSync(output, "utf8") };
};

const refusal = (given: Reply[]) => {
  const { writes, output } = start(given);
  assert.equal(output, "go=false\n");
  assert.deepEqual(writes[0], ["issue", "edit", "12", "--remove-label", "agent:implement", "--add-label", "agent:blocked"]);
  assert.deepEqual(writes[1]?.slice(0, 4), ["issue", "comment", "12", "--body"]);
  assert.match(writes[1]?.[4] ?? "", new RegExp(runUrl));
  assert.match(writes[1]?.[4] ?? "", /<!-- factory:status -->/);
  assert.equal(writes.length, 2);
  return writes[1]?.[4] ?? "";
};

describe("start", () => {
  test("refuses an issue without acceptance criteria", () => {
    assert.match(refusal(issue({ body: "## What to build\n\nA chip." })), /no `## Acceptance criteria`/);
  });

  test("refuses an issue with an open blocker, naming it, on any page", () => {
    const comment = refusal(issue({ blockers: [{ number: 6, state: "closed" }, { number: 7, state: "open" }] }));

    assert.match(comment, /open blocker: #7/);
    assert.doesNotMatch(comment, /#6/);
  });

  test("refuses an issue with sub-issues", () => {
    assert.match(refusal(issue({ subIssues: [{ number: 13, state: "open" }] })), /has sub-issues/);
  });

  test("refuses an issue that an open PR already closes, naming it", () => {
    const comment = refusal(issue({ pullRequests: [{ number: 31, body: "Fixes #120." }, { number: 32, body: "Closes #12.\n\nSummary" }] }));

    assert.match(comment, /open PR: #32/);
    assert.doesNotMatch(comment, /#31/);
  });

  test("lists every reason at once", () => {
    const comment = refusal(issue({ body: "", subIssues: [{ number: 13 }], blockers: [{ number: 7, state: "open" }] }));

    assert.match(comment, /Acceptance criteria/);
    assert.match(comment, /sub-issues/);
    assert.match(comment, /#7/);
  });

  test("starts a ready issue: trigger, ready-for-agent and blocked off, in-progress on, branch named from the title", () => {
    const { writes, output } = start(issue({ blockers: [{ number: 6, state: "closed" }], pullRequests: [{ number: 31, body: "Closes #120" }] }));

    assert.deepEqual(writes, [
      ["issue", "edit", "12", "--remove-label", "agent:implement,ready-for-agent,agent:blocked", "--add-label", "agent:in-progress"],
    ]);
    assert.equal(output, "go=true\nbranch=agent/issue-12-rename-the-chip-today-s-label\n");
  });
});
