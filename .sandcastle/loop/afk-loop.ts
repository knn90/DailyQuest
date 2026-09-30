export interface Issue {
  readonly number: number;
  readonly title: string;
  readonly body: string;
  readonly labels: readonly string[];
  readonly openBlockers: number;
}

export interface Backlog {
  readonly issues: readonly Issue[];
  readonly openPullRequestsCloses: readonly number[];
  readonly pushedBranches: readonly string[];
}

export interface PullRequest {
  readonly branch: string;
  readonly title: string;
  readonly body: string;
  readonly label: string;
}

export interface Tracker {
  backlog(): Promise<Backlog>;
  localBranches(issueNumber: number): Promise<string[]>;
  discardLeftover(branch: string): Promise<void>;
  pushBranch(branch: string): Promise<void>;
  openPullRequest(pullRequest: PullRequest): Promise<void>;
  removeLabel(issueNumber: number, label: string): Promise<void>;
}

export interface AgentSession {
  readonly worktreePath: string;
  implement(): Promise<{ commits: number }>;
  close(): Promise<void>;
}

export interface Agents {
  start(issue: Issue, branch: string): Promise<AgentSession>;
}

export interface HostTestRunner {
  run(worktreePath: string): Promise<{ passed: boolean; log: string }>;
}

export type Outcome =
  | { readonly issue: number; readonly kind: "pull-request"; readonly branch: string }
  | { readonly issue: number; readonly kind: "no-commits" }
  | { readonly issue: number; readonly kind: "host-test-failed"; readonly log: string };

export interface AfkLoopOptions {
  readonly tracker: Tracker;
  readonly agents: Agents;
  readonly hostTests: HostTestRunner;
  readonly cap?: number;
}

export const readyForAgent = "ready-for-agent";
const readyForHuman = "ready-for-human";
const priorities = ["priority:p0", "priority:p1", "priority:p2"];

export async function runAfkLoop({ tracker, agents, hostTests, cap = 5 }: AfkLoopOptions): Promise<Outcome[]> {
  const outcomes: Outcome[] = [];
  while (outcomes.length < cap) {
    const worked = new Set(outcomes.map((o) => o.issue));
    const issue = nextEligibleIssue(await tracker.backlog(), worked);
    if (!issue) break;
    outcomes.push(await work(issue, tracker, agents, hostTests));
  }
  return outcomes;
}

function nextEligibleIssue(backlog: Backlog, worked: Set<number>): Issue | undefined {
  const isEligible = (issue: Issue) =>
    issue.labels.includes(readyForAgent) &&
    issue.openBlockers === 0 &&
    !backlog.openPullRequestsCloses.includes(issue.number) &&
    !backlog.pushedBranches.some((branch) => branch.startsWith(`issue/${issue.number}-`)) &&
    !worked.has(issue.number);
  return backlog.issues.filter(isEligible).sort((a, b) => rank(a) - rank(b) || a.number - b.number)[0];
}

function rank(issue: Issue): number {
  const index = priorities.findIndex((priority) => issue.labels.includes(priority));
  return index === -1 ? priorities.length : index;
}

async function work(issue: Issue, tracker: Tracker, agents: Agents, hostTests: HostTestRunner): Promise<Outcome> {
  for (const leftover of await tracker.localBranches(issue.number)) await tracker.discardLeftover(leftover);

  const outcome = await attempt(issue, agents, hostTests);
  if (outcome.kind === "pull-request") await openPullRequest(issue, outcome.branch, tracker);
  return outcome;
}

async function attempt(issue: Issue, agents: Agents, hostTests: HostTestRunner): Promise<Outcome> {
  const branch = branchName(issue);
  const session = await agents.start(issue, branch);
  try {
    const { commits } = await session.implement();
    if (commits === 0) return { issue: issue.number, kind: "no-commits" };
    const testRun = await hostTests.run(session.worktreePath);
    if (!testRun.passed) return { issue: issue.number, kind: "host-test-failed", log: testRun.log };
    return { issue: issue.number, kind: "pull-request", branch };
  } finally {
    await session.close();
  }
}

async function openPullRequest(issue: Issue, branch: string, tracker: Tracker) {
  await tracker.pushBranch(branch);
  await tracker.openPullRequest({
    branch,
    title: `[#${issue.number}] - ${summary(issue)}`,
    body: `Closes #${issue.number}.\n\nImplemented by the AFK loop's Implementer in Docker. Host test run is a pass-through until #173; review arrives in #175.`,
    label: readyForHuman,
  });
  await tracker.removeLabel(issue.number, readyForAgent);
}

function summary(issue: Issue): string {
  return issue.title.replace(/^\[#\d+\]\s*/, "");
}

function branchName(issue: Issue): string {
  const words = summary(issue).toLowerCase().match(/[a-z0-9]+/g) ?? [];
  return `issue/${issue.number}-${words.slice(0, 4).join("-")}`;
}
