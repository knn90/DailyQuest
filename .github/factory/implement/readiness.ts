export interface Numbered {
  readonly number: number;
  readonly state?: string;
}

export interface PullRequest {
  readonly number: number;
  readonly body: string;
  readonly headRefName?: string;
  readonly isCrossRepository?: boolean;
}

export interface Issue {
  readonly number: number;
  readonly author: string;
  readonly authorCanWrite: boolean;
  readonly labeller: string;
  readonly labellerCanWrite: boolean;
  readonly body: string;
  readonly subIssues: readonly Numbered[];
  readonly blockers: readonly Numbered[];
  readonly openPullRequests: readonly PullRequest[];
}

const hasAcceptanceCriteria = (body: string) => /^##\s+Acceptance criteria\s*$/im.test(body);

const closes = (issue: number) => (pullRequest: PullRequest) =>
  new RegExp(`\\b(close[sd]?|fix(e[sd])?|resolve[sd]?)\\s+#${issue}\\b`, "i").test(pullRequest.body);

const isOnAgentBranch = (issue: number) => (pullRequest: PullRequest) =>
  !pullRequest.isCrossRepository && (pullRequest.headRefName?.startsWith(`agent/issue-${issue}-`) ?? false);

const list = (items: readonly Numbered[]) => items.map((item) => `#${item.number}`).join(", ");

export const refusals = (issue: Issue): string[] => {
  const openBlockers = issue.blockers.filter((blocker) => blocker.state === "open");
  const blocksRun = [closes(issue.number), isOnAgentBranch(issue.number)];
  const pullRequests = issue.openPullRequests.filter((pullRequest) => blocksRun.some((blocks) => blocks(pullRequest)));
  return [
    issue.labellerCanWrite ? [] : [`labelled by @${issue.labeller}, who lacks write access; only people with write access start a run`],
    issue.authorCanWrite ? [] : [`opened by @${issue.author}, who lacks write access; only text from people with write access reaches the agent`],
    hasAcceptanceCriteria(issue.body) ? [] : ["no `## Acceptance criteria` section"],
    openBlockers.length ? [`open blocker: ${list(openBlockers)}`] : [],
    issue.subIssues.length ? ["has sub-issues; label one of them instead"] : [],
    pullRequests.length ? [`open PR: ${list(pullRequests)}; close it first`] : [],
  ].flat();
};

export const branchFor = (number: string, title: string): string => {
  const slug = title.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+/, "").slice(0, 50).replace(/-+$/, "");
  return `agent/issue-${number}-${slug}`;
};
