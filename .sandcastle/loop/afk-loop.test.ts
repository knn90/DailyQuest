import assert from "node:assert/strict";
import { describe, test } from "node:test";
import {
  runAfkLoop,
  type AgentSession,
  type Agents,
  type Backlog,
  type HostTestRunner,
  type Issue,
  type LocalBranch,
  type PullRequest,
  type Tracker,
} from "./afk-loop.js";

describe("runAfkLoop", () => {
  test("empty backlog is a clean no-op", async () => {
    const { sut, calls } = makeSUT({ issues: [] });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, []);
    assert.deepEqual(calls, []);
  });

  test("only an Eligible issue is worked", async () => {
    const { sut, agents } = makeSUT({
      issues: [
        issue(1, { labels: ["needs-triage"] }),
        issue(2, { openBlockers: 1 }),
        issue(3),
        issue(4),
        issue(5),
      ],
      issuesWithOpenPullRequest: [3],
      pushedBranches: ["issue/4-earlier-work"],
    });

    await sut.run();

    assert.deepEqual(agents.startedIssues, [5]);
  });

  test("Eligible issues go by priority, unlabelled last, then lowest number", async () => {
    const { sut, agents } = makeSUT({
      issues: [
        issue(1),
        issue(2, { labels: ["ready-for-agent", "priority:p2"] }),
        issue(3, { labels: ["ready-for-agent", "priority:p0"] }),
        issue(4, { labels: ["ready-for-agent", "priority:p1"] }),
        issue(5, { labels: ["ready-for-agent", "priority:p0"] }),
      ],
    });

    await sut.run();

    assert.deepEqual(agents.startedIssues, [3, 5, 4, 2, 1]);
  });

  test("a green Attempt pushes the branch and opens a ready-for-human PR closing the issue", async () => {
    const { sut, tracker, calls } = makeSUT({ issues: [issue(12, { title: "[#9] - AFK loop tracer: pick issue → PR" })] });
    const branch = "issue/12-afk-loop-tracer-pick";

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 12, kind: "pull-request", branch }]);
    assert.deepEqual(calls, [
      `start ${branch}`,
      `close ${branch}`,
      `push ${branch}`,
      `open PR ${branch}`,
      "remove ready-for-agent from #12",
    ]);
    assert.equal(tracker.pullRequests[0]?.title, "[#12] - AFK loop tracer: pick issue → PR");
    assert.equal(tracker.pullRequests[0]?.label, "ready-for-human");
    assert.match(tracker.pullRequests[0]?.body ?? "", /^Closes #12\./);
  });

  test("a Leftover is discarded before the issue is redone", async () => {
    const { sut, calls } = makeSUT({
      issues: [issue(7, { title: "Fix streak" })],
      localBranches: { 7: [{ name: "issue/7-fix-streak", leftover: true }] },
    });

    const outcomes = await sut.run();

    assert.deepEqual(calls.slice(0, 2), ["discard issue/7-fix-streak", "start issue/7-fix-streak"]);
    assert.equal(outcomes[0]?.kind, "pull-request");
  });

  test("a local branch that isn't a Leftover is kept and its issue skipped", async () => {
    const { sut, agents, calls } = makeSUT({
      issues: [issue(1), issue(2)],
      localBranches: { 1: [{ name: "issue/1-my-work", leftover: false }] },
    });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes[0], { issue: 1, kind: "local-branch", branch: "issue/1-my-work" });
    assert.ok(!calls.some((call) => call.startsWith("discard")));
    assert.deepEqual(agents.startedIssues, [2]);
  });

  test("an Implementer with no commits opens no PR and the issue isn't picked again", async () => {
    const { sut, agents, tracker } = makeSUT({ issues: [issue(1), issue(2)], commits: { 1: 0 } });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes.map((o) => [o.issue, o.kind]), [
      [1, "no-commits"],
      [2, "pull-request"],
    ]);
    assert.deepEqual(agents.startedIssues, [1, 2]);
    assert.deepEqual(tracker.pushed, ["issue/2-issue-2"]);
  });

  test("a dirty worktree after the Implementer opens no PR", async () => {
    const { sut, tracker } = makeSUT({ issues: [issue(1)], dirty: [1] });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 1, kind: "dirty-worktree" }]);
    assert.deepEqual(tracker.pushed, []);
  });

  test("a failed Host test run opens no PR", async () => {
    const { sut, tracker } = makeSUT({ issues: [issue(1)], hostTestLog: "error: boom" });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 1, kind: "host-test-failed", log: "error: boom" }]);
    assert.deepEqual(tracker.pushed, []);
  });

  test("an adapter error is reported and stops the loop", async () => {
    const { sut, agents } = makeSUT({ issues: [issue(1), issue(2)], pushFails: true });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 1, kind: "error", message: "Error: push rejected" }]);
    assert.deepEqual(agents.startedIssues, [1]);
  });

  test("the loop stops at the cap, 5 by default", async () => {
    const issues = Array.from({ length: 7 }, (_, i) => issue(i + 1));
    const byDefault = makeSUT({ issues });
    const capped = makeSUT({ issues });

    await byDefault.sut.run();
    await capped.sut.run(2);

    assert.deepEqual(byDefault.agents.startedIssues, [1, 2, 3, 4, 5]);
    assert.deepEqual(capped.agents.startedIssues, [1, 2]);
  });
});

// MARK: - Helpers

interface Fixture {
  issues: Issue[];
  issuesWithOpenPullRequest?: number[];
  pushedBranches?: string[];
  localBranches?: Record<number, LocalBranch[]>;
  commits?: Record<number, number>;
  dirty?: number[];
  hostTestLog?: string;
  pushFails?: boolean;
}

function makeSUT(fixture: Fixture) {
  const calls: string[] = [];
  const tracker = new SpyTracker(fixture, calls);
  const agents = new SpyAgents(fixture, calls);
  const hostTests = new StubHostTestRunner(fixture.hostTestLog);
  const sut = { run: (cap?: number) => runAfkLoop({ tracker, agents, hostTests, cap }) };
  return { sut, tracker, agents, calls };
}

function issue(number: number, overrides: Partial<Issue> = {}): Issue {
  return { number, title: `Issue ${number}`, body: "", labels: ["ready-for-agent"], openBlockers: 0, ...overrides };
}

class SpyTracker implements Tracker {
  issues: Issue[];
  pushedBranches: string[];
  pushed: string[] = [];
  pullRequests: PullRequest[] = [];

  constructor(
    private readonly fixture: Fixture,
    private readonly calls: string[],
  ) {
    this.issues = fixture.issues;
    this.pushedBranches = [...(fixture.pushedBranches ?? [])];
  }

  async backlog(): Promise<Backlog> {
    return {
      issues: this.issues,
      issuesWithOpenPullRequest: this.fixture.issuesWithOpenPullRequest ?? [],
      pushedBranches: this.pushedBranches,
    };
  }

  async pushBranch(branch: string) {
    if (this.fixture.pushFails) throw new Error("push rejected");
    this.calls.push(`push ${branch}`);
    this.pushed.push(branch);
    this.pushedBranches.push(branch);
  }

  async openPullRequest(pullRequest: PullRequest) {
    this.calls.push(`open PR ${pullRequest.branch}`);
    this.pullRequests.push(pullRequest);
  }

  async removeLabel(issueNumber: number, label: string) {
    this.calls.push(`remove ${label} from #${issueNumber}`);
    this.issues = this.issues.map((i) =>
      i.number === issueNumber ? { ...i, labels: i.labels.filter((l) => l !== label) } : i,
    );
  }
}

class SpyAgents implements Agents {
  startedIssues: number[] = [];

  constructor(
    private readonly fixture: Fixture,
    private readonly calls: string[],
  ) {}

  async localBranches(issueNumber: number) {
    return this.fixture.localBranches?.[issueNumber] ?? [];
  }

  async discardLeftover(branch: string) {
    this.calls.push(`discard ${branch}`);
  }

  async start(issue: Issue, branch: string): Promise<AgentSession> {
    this.calls.push(`start ${branch}`);
    this.startedIssues.push(issue.number);
    return {
      worktreePath: `/worktrees/${branch}`,
      implement: async () => ({
        commits: this.fixture.commits?.[issue.number] ?? 1,
        dirty: this.fixture.dirty?.includes(issue.number) ?? false,
      }),
      close: async () => {
        this.calls.push(`close ${branch}`);
      },
    };
  }
}

class StubHostTestRunner implements HostTestRunner {
  constructor(private readonly failureLog?: string) {}

  async run() {
    return this.failureLog ? { passed: false, log: this.failureLog } : { passed: true, log: "" };
  }
}
