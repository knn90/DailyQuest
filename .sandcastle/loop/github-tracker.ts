import { readyForAgent, type Issue, type Tracker } from "./afk-loop.js";
import { configDir, gh, hostGit, hostGitWithGitHub, repo, repoUrl } from "./host.js";

interface RestIssue {
  number: number;
  title: string;
  body: string | null;
  labels: { name: string }[];
  pull_request?: unknown;
  issue_dependencies_summary?: { blocked_by: number };
}

function openIssues(): Issue[] {
  const pages: RestIssue[][] = JSON.parse(
    gh("api", "--paginate", "--slurp", `repos/${repo}/issues?state=open&labels=${readyForAgent}&per_page=100`),
  );
  return pages
    .flat()
    .filter((issue) => !issue.pull_request)
    .map((issue) => ({
      number: issue.number,
      title: issue.title,
      body: issue.body ?? "",
      labels: issue.labels.map((label) => label.name),
      openBlockers: issue.issue_dependencies_summary?.blocked_by ?? 0,
    }));
}

function openPullRequestsCloses(): number[] {
  const pullRequests: { closingIssuesReferences: { number: number }[] }[] = JSON.parse(
    gh("pr", "list", "-R", repo, "--state", "open", "--limit", "200", "--json", "closingIssuesReferences"),
  );
  return pullRequests.flatMap((pullRequest) => pullRequest.closingIssuesReferences.map((issue) => issue.number));
}

function pushedBranches(): string[] {
  return gh("api", "--paginate", `repos/${repo}/branches?per_page=100`, "--jq", ".[].name").split("\n").filter(Boolean);
}

function worktreePath(branch: string): string | undefined {
  const entries = hostGit("worktree", "list", "--porcelain").split("\n\n");
  const entry = entries.find((e) => e.includes(`\nbranch refs/heads/${branch}`));
  return entry?.match(/^worktree (.+)$/m)?.[1];
}

export const githubTracker: Tracker = {
  async backlog() {
    return { issues: openIssues(), openPullRequestsCloses: openPullRequestsCloses(), pushedBranches: pushedBranches() };
  },

  async localBranches(issueNumber) {
    return hostGit("branch", "--list", `issue/${issueNumber}-*`, "--format=%(refname:short)").split("\n").filter(Boolean);
  },

  async discardLeftover(branch) {
    hostGit("worktree", "prune");
    const path = worktreePath(branch);
    if (path && !path.startsWith(`${configDir}worktrees/`)) throw new Error(`${branch} is checked out at ${path}, not a Leftover`);
    if (path) hostGit("worktree", "remove", "--force", path);
    hostGit("branch", "-D", branch);
  },

  async pushBranch(branch) {
    hostGitWithGitHub("push", repoUrl, `refs/heads/${branch}:refs/heads/${branch}`);
  },

  async openPullRequest({ branch, title, body, label }) {
    gh("pr", "create", "-R", repo, "--base", "main", "--head", branch, "--title", title, "--body", body, "--label", label);
  },

  async removeLabel(issueNumber, label) {
    gh("issue", "edit", String(issueNumber), "-R", repo, "--remove-label", label);
  },
};
