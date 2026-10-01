import { readyForAgent, type Issue, type Tracker } from "./afk-loop.js";
import { gh, hostGitWithGitHub, lines, repo, repoUrl } from "./host.js";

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

function issuesWithOpenPullRequest(): number[] {
  const pullRequests: { closingIssuesReferences: { number: number }[] }[] = JSON.parse(
    gh("pr", "list", "-R", repo, "--state", "open", "--limit", "200", "--json", "closingIssuesReferences"),
  );
  return pullRequests.flatMap((pullRequest) => pullRequest.closingIssuesReferences.map((issue) => issue.number));
}

function pushedBranches(): string[] {
  return lines(gh("api", "--paginate", `repos/${repo}/branches?per_page=100`, "--jq", ".[].name"));
}

export const githubTracker: Tracker = {
  async backlog() {
    return { issues: openIssues(), issuesWithOpenPullRequest: issuesWithOpenPullRequest(), pushedBranches: pushedBranches() };
  },

  async pushBranch(branch) {
    hostGitWithGitHub("push", repoUrl, `refs/heads/${branch}:refs/heads/${branch}`);
  },

  async openPullRequest({ branch, title, body, label, draft }) {
    const args = ["pr", "create", "-R", repo, "--base", "main", "--head", branch, "--title", title, "--body", body, "--label", label];
    return gh(...args, ...(draft ? ["--draft"] : [])).trim();
  },

  async comment(issueNumber, body) {
    gh("issue", "comment", String(issueNumber), "-R", repo, "--body", body);
  },

  async relabel(issueNumber, { remove, add }) {
    gh("issue", "edit", String(issueNumber), "-R", repo, "--remove-label", remove, ...(add ? ["--add-label", add] : []));
  },
};
