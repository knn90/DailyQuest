import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, test } from "node:test";
import { fakeGh, type Reply } from "../shared/fake-gh.js";

const script = new URL("./after-test.ts", import.meta.url);
const actScript = new URL("./after-test-act.ts", import.meta.url);
const repository = { full_name: "knn90/DailyQuest" };
const runUrl = "https://github.com/knn90/DailyQuest/actions/runs/7";

const testRun = (overrides: Record<string, unknown> = {}) => ({
  workflow_run: {
    id: 7,
    run_attempt: 2,
    conclusion: "failure",
    head_branch: "agent/issue-12-rename-chip",
    head_sha: "abc1234def",
    html_url: runUrl,
    repository,
    head_repository: repository,
    ...overrides,
  },
});

const ran = (name: string, conclusion: string) => ({ name, conclusion, runner_id: 1000000074, runner_name: "GitHub Actions 1000000074" });
const neverGotRunner = (name: string) => ({ name, conclusion: "cancelled", runner_id: 0, runner_name: "" });

const ours = { number: 31, headRefOid: "abc1234def", isCrossRepository: false };
const forkPullRequest = (headRefOid: string) => ({ number: 99, headRefOid, isCrossRepository: true });

const replies = (jobs: unknown[], pullRequests: unknown[] = [ours]): Reply[] => [
  { args: ["pr", "list"], stdout: JSON.stringify(pullRequests) },
  ...[1, 2, 3, 4].map((attempt) => ({
    args: ["api", `repos/{owner}/{repo}/actions/runs/7/attempts/${attempt}/jobs`],
    stdout: JSON.stringify({ total_count: jobs.length, jobs }),
  })),
];

const iosFailed = replies([ran("Choose platforms", "success"), ran("iOS", "failure"), ran("Test", "failure")]);

const isRead = (call: string) => call.startsWith("pr list ") || /^api \S+\/jobs$/.test(call);

const decide = (event: unknown, given = iosFailed) => {
  const gh = fakeGh(given);
  const dir = mkdtempSync(join(tmpdir(), "after-test-"));
  const output = join(dir, "output");
  writeFileSync(output, "");
  const eventPath = gh.writeFile("event.json", event);
  gh.run(script, { GITHUB_EVENT_PATH: eventPath, GITHUB_OUTPUT: output });
  const outputs = Object.fromEntries(readFileSync(output, "utf8").split("\n").filter(Boolean).map((line) => line.split("=")));
  return { gh, eventPath, outputs, calls: gh.calls() };
};

const writesFor = (event: unknown, given = iosFailed) => {
  const { gh, eventPath, outputs } = decide(event, given);
  if (outputs.action !== "none") {
    gh.run(actScript, { GITHUB_EVENT_PATH: eventPath, ACTION: outputs.action ?? "", PULL_REQUEST: outputs.pull_request ?? "" });
  }
  return gh.calls().filter((args) => !isRead(args.join(" ")));
};

describe("after-test", () => {
  test("decides with reads only, so the App token is minted only when there's something to do", () => {
    for (const event of [testRun(), testRun({ head_repository: { full_name: "stranger/DailyQuest" } }), testRun({ conclusion: "success" })]) {
      const { calls } = decide(event);

      assert.deepEqual(calls.filter((args) => !isRead(args.join(" "))), []);
    }
    assert.deepEqual(decide(testRun({ head_repository: { full_name: "stranger/DailyQuest" } })).outputs, { action: "none", pull_request: "" });
    assert.deepEqual(decide(testRun()).outputs, { action: "block", pull_request: "31" });
  });

  test("acting refuses an action it doesn't know, writing nothing", () => {
    for (const action of ["none", "blok", ""]) {
      const gh = fakeGh(iosFailed);
      const eventPath = gh.writeFile("event.json", testRun());

      assert.throws(() => gh.run(actScript, { GITHUB_EVENT_PATH: eventPath, ACTION: action, PULL_REQUEST: "31" }));
      assert.deepEqual(gh.calls(), []);
    }
  });

  test("blocks a Factory PR whose tests failed on its latest commit, with the run link", () => {
    const writes = writesFor(testRun());

    assert.deepEqual(writes[0], ["api", "--method", "POST", "repos/{owner}/{repo}/issues/31/labels", "-f", "labels[]=agent:blocked"]);
    assert.equal(writes[1]?.slice(0, 4).join(" "), "pr comment 31 --body");
    assert.match(writes[1]?.[4] ?? "", /Tests failed on abc1234/);
    assert.match(writes[1]?.[4] ?? "", new RegExp(runUrl));
    assert.equal(writes.length, 2);
  });

  test("blocks when a job ran out of time, which GitHub reports as cancelled", () => {
    const timedOut = replies([ran("Choose platforms", "success"), ran("iOS", "cancelled"), ran("Test", "failure")]);

    assert.equal(writesFor(testRun({ conclusion: "cancelled" }), timedOut).length, 2);
  });

  test("leaves a PR alone when its tests pass", () => {
    assert.deepEqual(writesFor(testRun({ conclusion: "success" })), []);
  });

  test("leaves a person's PR alone", () => {
    assert.deepEqual(writesFor(testRun({ head_branch: "issue/12-rename-chip" })), []);
  });

  test("leaves the PR alone when a newer commit was pushed since", () => {
    assert.deepEqual(writesFor(testRun(), replies([ran("iOS", "failure")], [{ ...ours, headRefOid: "fff9999" }])), []);
  });

  test("leaves a fork's PR alone, whatever its branch is called", () => {
    assert.deepEqual(writesFor(testRun({ head_repository: { full_name: "stranger/DailyQuest" } })), []);
  });

  test("acts on our PR, not a fork's PR on a same-named branch listed first", () => {
    const jobs = [ran("iOS", "failure"), ran("Test", "failure")];

    for (const fork of [forkPullRequest("abc1234def"), forkPullRequest("fff9999")]) {
      const { outputs, calls } = decide(testRun(), replies(jobs, [fork, ours]));

      assert.deepEqual(outputs, { action: "block", pull_request: "31" });
      assert.match(calls.find((args) => args[1] === "list")?.join(" ") ?? "", /isCrossRepository/);
    }
    assert.deepEqual(decide(testRun(), replies(jobs, [forkPullRequest("abc1234def")])).outputs, { action: "none", pull_request: "" });
  });

  test("still reruns our PR when a fork's PR on a same-named branch is listed first", () => {
    const noMac = replies([neverGotRunner("iOS"), ran("Test", "failure")], [forkPullRequest("fff9999"), ours]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 1 }), noMac), [["run", "rerun", "7", "--failed"]]);
  });

  test("reruns the failed jobs when a job never got a Mac", () => {
    const noMac = replies([ran("Choose platforms", "success"), neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 1 }), noMac), [["run", "rerun", "7", "--failed"]]);
  });

  test("reruns a person's PR too when a job never got a Mac", () => {
    const noMac = replies([neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 1, head_branch: "issue/12-rename-chip" }), noMac), [["run", "rerun", "7", "--failed"]]);
  });

  test("stops after 3 tries without a Mac and says so, without blocking", () => {
    const noMac = replies([neverGotRunner("iOS"), ran("Test", "failure")]);

    const writes = writesFor(testRun({ run_attempt: 3 }), noMac);

    assert.equal(writes.length, 1);
    assert.equal(writes[0]?.slice(0, 4).join(" "), "pr comment 31 --body");
    assert.match(writes[0]?.[4] ?? "", /No Mac available after 3 tries/);
  });

  test("blocks a real failure even when another job got no Mac", () => {
    const mixed = replies([ran("Android", "failure"), neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 1 }), mixed).map((args) => args[0]), ["api", "pr"]);
  });

  test("still reruns on the second try", () => {
    const noMac = replies([neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 2 }), noMac), [["run", "rerun", "7", "--failed"]]);
  });

  test("treats a job GitHub never assigned a runner, with null ids, as no Mac", () => {
    const noMac = replies([{ name: "iOS", conclusion: "cancelled", runner_id: null, runner_name: null }, ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 1 }), noMac), [["run", "rerun", "7", "--failed"]]);
  });

  test("leaves a run someone cancelled alone, even with jobs still queued", () => {
    const cancelled = replies([ran("Choose platforms", "success"), neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ conclusion: "cancelled", run_attempt: 1 }), cancelled), []);
  });

  test("comments about no Mac only once, at the last try", () => {
    const noMac = replies([neverGotRunner("iOS"), ran("Test", "failure")]);

    assert.deepEqual(writesFor(testRun({ run_attempt: 4 }), noMac), []);
  });

  test("blocks a Factory PR whose Test workflow could not start", () => {
    assert.equal(writesFor(testRun({ conclusion: "startup_failure" }), replies([])).length, 2);
  });

  test("blocks when only the Test job itself failed", () => {
    const onlyTest = replies([ran("Choose platforms", "success"), ran("iOS", "success"), ran("Test", "failure")]);

    assert.equal(writesFor(testRun(), onlyTest).length, 2);
  });
});
