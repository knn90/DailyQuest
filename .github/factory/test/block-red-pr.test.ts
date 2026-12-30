import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { fakeGh } from "../shared/fake-gh.js";

const script = new URL("./block-red-pr.ts", import.meta.url);
const repository = { full_name: "knn90/DailyQuest" };
const runUrl = "https://github.com/knn90/DailyQuest/actions/runs/7";

const testRun = (overrides: Record<string, unknown> = {}) => ({
  workflow_run: {
    conclusion: "failure",
    head_branch: "agent/issue-12-rename-chip",
    head_sha: "abc1234def",
    html_url: runUrl,
    repository,
    head_repository: repository,
    ...overrides,
  },
});

const openPullRequest = (headRefOid = "abc1234def") => [
  { args: ["pr", "list"], stdout: JSON.stringify([{ number: 31, headRefOid }]) },
];

const blockedWith = (event: unknown, replies = openPullRequest()) => {
  const gh = fakeGh(replies);
  gh.run(script, { GITHUB_EVENT_PATH: gh.writeFile("event.json", event) });
  return gh.calls().filter(([command, action]) => !(command === "pr" && action === "list"));
};

describe("block-red-pr", () => {
  test("blocks a Factory PR whose tests went red on its latest commit, with the run link", () => {
    const writes = blockedWith(testRun());

    assert.deepEqual(writes[0], ["api", "--method", "POST", "repos/{owner}/{repo}/issues/31/labels", "-f", "labels[]=agent:blocked"]);
    assert.equal(writes[1]?.slice(0, 4).join(" "), "pr comment 31 --body");
    assert.match(writes[1]?.[4] ?? "", /Tests failed on abc1234/);
    assert.match(writes[1]?.[4] ?? "", new RegExp(runUrl));
    assert.equal(writes.length, 2);
  });

  test("leaves a PR alone when its tests pass", () => {
    assert.deepEqual(blockedWith(testRun({ conclusion: "success" })), []);
  });

  test("leaves a person's PR alone", () => {
    assert.deepEqual(blockedWith(testRun({ head_branch: "issue/12-rename-chip" })), []);
  });

  test("blocks when the tests ran out of time", () => {
    assert.equal(blockedWith(testRun({ conclusion: "timed_out" })).length, 2);
  });

  test("leaves the PR alone when a newer commit was pushed since", () => {
    assert.deepEqual(blockedWith(testRun(), openPullRequest("fff9999")), []);
  });

  test("leaves a fork's PR alone, whatever its branch is called", () => {
    assert.deepEqual(blockedWith(testRun({ head_repository: { full_name: "stranger/DailyQuest" } })), []);
  });
});
