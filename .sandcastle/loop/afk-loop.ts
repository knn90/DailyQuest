export interface Issue {
  readonly number: number;
  readonly title: string;
  readonly body: string;
  readonly labels: readonly string[];
  readonly openBlockers: number;
}

export interface Backlog {
  readonly issues: readonly Issue[];
  readonly issuesWithOpenPullRequest: readonly number[];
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
  pushBranch(branch: string): Promise<void>;
  openPullRequest(pullRequest: PullRequest): Promise<void>;
  removeLabel(issueNumber: number, label: string): Promise<void>;
}

export interface LocalBranch {
  readonly name: string;
  readonly leftover: boolean;
}

export interface AgentSession {
  readonly worktreePath: string;
  gitSnapshot(): Promise<string>;
  implement(feedback?: string): Promise<{ commits: number }>;
  prepareHostTest(): Promise<{ dirty: boolean; changedFiles: string[] }>;
  close(): Promise<void>;
  abandon(): Promise<void>;
}

export interface Agents {
  localBranches(issueNumber: number): Promise<LocalBranch[]>;
  discardLeftover(branch: string): Promise<void>;
  start(issue: Issue, branch: string): Promise<AgentSession>;
}

export interface HostTestRunner {
  run(worktreePath: string, branch: string): Promise<{ passed: boolean; log: string }>;
}

export type Outcome =
  | { readonly issue: number; readonly kind: "pull-request"; readonly branch: string }
  | { readonly issue: number; readonly kind: "no-commits" }
  | { readonly issue: number; readonly kind: "handoff"; readonly reason: "diff-guard"; readonly files: string[] }
  | { readonly issue: number; readonly kind: "handoff"; readonly reason: "attempt-budget"; readonly log: string }
  | { readonly issue: number; readonly kind: "git-changed" }
  | { readonly issue: number; readonly kind: "local-branch"; readonly branch: string }
  | { readonly issue: number; readonly kind: "error"; readonly message: string };

export interface AfkLoopOptions {
  readonly tracker: Tracker;
  readonly agents: Agents;
  readonly hostTests: HostTestRunner;
  readonly cap?: number;
}

export const defaultCap = 5;
export const readyForAgent = "ready-for-agent";
const readyForHuman = "ready-for-human";
const priorities = ["priority:p0", "priority:p1", "priority:p2"];
const attemptBudget = 3;
const dirtyFeedback = "Your last run left uncommitted changes. Commit all changes: the host only tests a clean HEAD.";

export function issueBranchPrefix(issueNumber: number): string {
  return `issue/${issueNumber}-`;
}

export async function runAfkLoop(loop: AfkLoopOptions): Promise<Outcome[]> {
  const cap = loop.cap ?? defaultCap;
  const outcomes: Outcome[] = [];
  const worked = () => outcomes.filter((o) => o.kind !== "local-branch").length;
  while (worked() < cap) {
    const seen = new Set(outcomes.map((o) => o.issue));
    const issue = nextEligibleIssue(await loop.tracker.backlog(), seen);
    if (!issue) break;
    const outcome = await work(issue, loop).catch(
      (error: unknown): Outcome => ({ issue: issue.number, kind: "error", message: String(error) }),
    );
    outcomes.push(outcome);
    if (outcome.kind === "error" || outcome.kind === "git-changed") break;
  }
  return outcomes;
}

function nextEligibleIssue(backlog: Backlog, seen: Set<number>): Issue | undefined {
  const isEligible = (issue: Issue) =>
    issue.labels.includes(readyForAgent) &&
    issue.openBlockers === 0 &&
    !backlog.issuesWithOpenPullRequest.includes(issue.number) &&
    !backlog.pushedBranches.some((branch) => branch.startsWith(issueBranchPrefix(issue.number))) &&
    !seen.has(issue.number);
  return backlog.issues.filter(isEligible).sort((a, b) => rank(a) - rank(b) || a.number - b.number)[0];
}

function rank(issue: Issue): number {
  const index = priorities.findIndex((priority) => issue.labels.includes(priority));
  return index === -1 ? priorities.length : index;
}

async function work(issue: Issue, loop: AfkLoopOptions): Promise<Outcome> {
  const localBranches = await loop.agents.localBranches(issue.number);
  const kept = localBranches.find((branch) => !branch.leftover);
  if (kept) return { issue: issue.number, kind: "local-branch", branch: kept.name };
  for (const leftover of localBranches) await loop.agents.discardLeftover(leftover.name);

  const outcome = await runSession(issue, loop);
  if (outcome.kind === "pull-request") await openPullRequest(issue, outcome.branch, loop.tracker);
  return outcome;
}

async function runSession(issue: Issue, loop: AfkLoopOptions): Promise<Outcome> {
  const branch = branchName(issue);
  const session = await loop.agents.start(issue, branch);
  let outcome: Outcome | undefined;
  try {
    outcome = await spendAttempts(issue, branch, session, loop.hostTests);
    return outcome;
  } finally {
    if (outcome?.kind === "git-changed") await session.abandon();
    else await session.close();
  }
}

async function spendAttempts(issue: Issue, branch: string, session: AgentSession, hostTests: HostTestRunner): Promise<Outcome> {
  let commits = 0;
  let headFailedHostTests = false;
  let feedback: string | undefined;
  for (let failures = 0; failures < attemptBudget; failures++) {
    const snapshot = await session.gitSnapshot();
    const newCommits = (await session.implement(feedback)).commits;
    if ((await session.gitSnapshot()) !== snapshot) return { issue: issue.number, kind: "git-changed" };
    commits += newCommits;
    if (newCommits > 0) headFailedHostTests = false;

    const { dirty, changedFiles } = await session.prepareHostTest();
    if (dirty) {
      feedback = dirtyFeedback;
      continue;
    }
    if (commits === 0) return { issue: issue.number, kind: "no-commits" };
    const guarded = changedFiles.filter(isGuarded);
    if (guarded.length > 0) return { issue: issue.number, kind: "handoff", reason: "diff-guard", files: guarded };
    if (headFailedHostTests) continue;

    const testRun = await hostTests.run(session.worktreePath, branch);
    if (testRun.passed) return { issue: issue.number, kind: "pull-request", branch };
    headFailedHostTests = true;
    feedback = testRun.log;
  }
  return { issue: issue.number, kind: "handoff", reason: "attempt-budget", log: feedback ?? "" };
}

function isGuarded(path: string): boolean {
  const segments = path.split("/");
  const file = segments.at(-1) ?? "";
  return (
    segments[0] === ".sandcastle" ||
    ["Package.swift", "Package.resolved"].includes(file) ||
    [".pbxproj", ".xcconfig", ".sh"].some((extension) => file.endsWith(extension)) ||
    segments.slice(0, -1).some((dir) => dir === ".swiftpm" || dir === "scripts" || dir.endsWith(".xcodeproj") || dir.endsWith(".xcworkspace"))
  );
}

async function openPullRequest(issue: Issue, branch: string, tracker: Tracker) {
  await tracker.pushBranch(branch);
  await tracker.openPullRequest({
    branch,
    title: `[#${issue.number}] - ${summary(issue)}`,
    body: [
      `Closes #${issue.number}.`,
      "Implemented by the AFK loop's Implementer in Docker.",
      "Verified: the Host test run passed (every package's tests and the app build on the iPhone 17 simulator). No Reviewer yet (#175).",
    ].join("\n\n"),
    label: readyForHuman,
  });
  await tracker.removeLabel(issue.number, readyForAgent);
}

function summary(issue: Issue): string {
  return issue.title.replace(/^\[#\d+\]\s*(-\s*)?/, "");
}

function branchName(issue: Issue): string {
  const words = summary(issue).toLowerCase().match(/[a-z0-9]+/g) ?? [];
  return `${issueBranchPrefix(issue.number)}${words.slice(0, 4).join("-")}`;
}
