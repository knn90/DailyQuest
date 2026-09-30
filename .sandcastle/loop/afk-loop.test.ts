import assert from "node:assert/strict";
import { describe, test } from "node:test";
import {
  runAfkLoop,
  type AgentSession,
  type Agents,
  type Backlog,
  type HostTestRunner,
  type Issue,
  type PullRequest,
  type Tracker,
} from "./afk-loop.js";

describe("runAfkLoop", () => {
  test("empty backlog is a clean no-op", async () => {
    const { sut, tracker, agents } = makeSUT({ issues: [] });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, []);
    assert.deepEqual(agents.started, []);
    assert.deepEqual(tracker.pushed, []);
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
      openPullRequestsCloses: [3],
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
    const { sut, tracker, agents } = makeSUT({ issues: [issue(12, { title: "[#9] AFK loop tracer: pick issue → PR" })] });
    const branch = "issue/12-afk-loop-tracer-pick";

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 12, kind: "pull-request", branch }]);
    assert.deepEqual(agents.started, [{ issue: 12, branch }]);
    assert.deepEqual(agents.closed, [12]);
    assert.deepEqual(tracker.pushed, [branch]);
    assert.equal(tracker.pullRequests.length, 1);
    assert.equal(tracker.pullRequests[0]?.branch, branch);
    assert.equal(tracker.pullRequests[0]?.label, "ready-for-human");
    assert.match(tracker.pullRequests[0]?.title ?? "", /^\[#12\] - AFK loop tracer: pick issue → PR$/);
    assert.match(tracker.pullRequests[0]?.body ?? "", /^Closes #12\./);
    assert.deepEqual(tracker.removedLabels, [{ issue: 12, label: "ready-for-agent" }]);
  });

  test("a Leftover is discarded and the issue redone", async () => {
    const { sut, tracker, agents } = makeSUT({
      issues: [issue(7, { title: "Fix streak" })],
      localBranches: { 7: ["issue/7-fix-streak"] },
    });

    const outcomes = await sut.run();

    assert.deepEqual(agents.started, [{ issue: 7, branch: "issue/7-fix-streak", leftoversDiscarded: ["issue/7-fix-streak"] }]);
    assert.equal(outcomes[0]?.kind, "pull-request");
  });

  test("an Implementer with no commits opens no PR and the issue isn't picked again", async () => {
    const { sut, tracker, agents } = makeSUT({ issues: [issue(1), issue(2)], commits: { 1: 0 } });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes.map((o) => [o.issue, o.kind]), [
      [1, "no-commits"],
      [2, "pull-request"],
    ]);
    assert.deepEqual(agents.startedIssues, [1, 2]);
    assert.deepEqual(tracker.pushed, ["issue/2-issue-2"]);
  });

  test("a failed Host test run opens no PR", async () => {
    const { sut, tracker } = makeSUT({ issues: [issue(1)], hostTestLog: "error: boom" });

    const outcomes = await sut.run();

    assert.deepEqual(outcomes, [{ issue: 1, kind: "host-test-failed", log: "error: boom" }]);
    assert.deepEqual(tracker.pushed, []);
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
  openPullRequestsCloses?: number[];
  pushedBranches?: string[];
  localBranches?: Record<number, string[]>;
  commits?: Record<number, number>;
  hostTestLog?: string;
}

function makeSUT(fixture: Fixture) {
  const tracker = new FakeTracker(fixture);
  const agents = new SpyAgents(fixture.commits ?? {}, tracker);
  const hostTests: HostTestRunner = {
    run: async () => (fixture.hostTestLog ? { passed: false, log: fixture.hostTestLog } : { passed: true, log: "" }),
  };
  const sut = { run: (cap?: number) => runAfkLoop({ tracker, agents, hostTests, cap }) };
  return { sut, tracker, agents };
}

function issue(number: number, overrides: Partial<Issue> = {}): Issue {
  return { number, title: `Issue ${number}`, body: "", labels: ["ready-for-agent"], openBlockers: 0, ...overrides };
}

class FakeTracker implements Tracker {
  issues: Issue[];
  openPullRequestsCloses: number[];
  pushedBranches: string[];
  local: Record<number, string[]>;
  discarded: string[] = [];
  pushed: string[] = [];
  pullRequests: PullRequest[] = [];
  removedLabels: { issue: number; label: string }[] = [];

  constructor(fixture: Fixture) {
    this.issues = fixture.issues;
    this.openPullRequestsCloses = fixture.openPullRequestsCloses ?? [];
    this.pushedBranches = fixture.pushedBranches ?? [];
    this.local = fixture.localBranches ?? {};
  }

  async backlog(): Promise<Backlog> {
    return { issues: this.issues, openPullRequestsCloses: this.openPullRequestsCloses, pushedBranches: this.pushedBranches };
  }

  async localBranches(issueNumber: number) {
    return this.local[issueNumber] ?? [];
  }

  async discardLeftover(branch: string) {
    this.discarded.push(branch);
  }

  async pushBranch(branch: string) {
    this.pushed.push(branch);
    this.pushedBranches.push(branch);
  }

  async openPullRequest(pullRequest: PullRequest) {
    this.pullRequests.push(pullRequest);
  }

  async removeLabel(issueNumber: number, label: string) {
    this.removedLabels.push({ issue: issueNumber, label });
    this.issues = this.issues.map((i) =>
      i.number === issueNumber ? { ...i, labels: i.labels.filter((l) => l !== label) } : i,
    );
  }
}

class SpyAgents implements Agents {
  started: { issue: number; branch: string; leftoversDiscarded?: string[] }[] = [];
  closed: number[] = [];

  constructor(
    private readonly commits: Record<number, number>,
    private readonly tracker: FakeTracker,
  ) {}

  get startedIssues() {
    return this.started.map((s) => s.issue);
  }

  async start(issue: Issue, branch: string): Promise<AgentSession> {
    const leftoversDiscarded = this.tracker.discarded.length ? [...this.tracker.discarded] : undefined;
    this.started.push({ issue: issue.number, branch, ...(leftoversDiscarded && { leftoversDiscarded }) });
    return {
      worktreePath: `/worktrees/${branch}`,
      implement: async () => ({ commits: this.commits[issue.number] ?? 1 }),
      close: async () => {
        this.closed.push(issue.number);
      },
    };
  }
}
