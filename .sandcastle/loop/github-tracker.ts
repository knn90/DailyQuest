import { issueBranchPattern, readyForAgent, type Issue, type RevisionPullRequest, type Tracker } from "./afk-loop.js";
import { gh, hostGitWithGitHub, lines, repo, repoUrl } from "./host.js";
import { openFeedback, revisionNumber, type AuthoredComment } from "./review-feedback.js";

interface RestIssue {
  number: number;
  title: string;
  body: string | null;
  labels: { name: string }[];
  state: string;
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
    .map(toIssue);
}

function toIssue(issue: RestIssue): Issue {
  return {
    number: issue.number,
    title: issue.title,
    body: issue.body ?? "",
    labels: issue.labels.map((label) => label.name),
    openBlockers: issue.issue_dependencies_summary?.blocked_by ?? 0,
  };
}

const [owner, name] = repo.split("/") as [string, string];

function graphql<Data>(query: string, variables: Record<string, string | number>): Data {
  const fields = Object.entries(variables).flatMap(([key, value]) => [typeof value === "number" ? "-F" : "-f", `${key}=${value}`]);
  return JSON.parse(gh("api", "graphql", "-f", `query=${query}`, ...fields)).data;
}

const revisionPullRequestsQuery = `query($owner: String!, $name: String!, $label: String!) {
  repository(owner: $owner, name: $name) {
    pullRequests(states: OPEN, labels: [$label], first: 50, orderBy: { field: CREATED_AT, direction: ASC }) {
      nodes { number headRefName isCrossRepository comments(last: 100) { nodes { body } } }
    }
  }
}`;

const authored = "author { login } authorAssociation body";

const feedbackQuery = `query($owner: String!, $name: String!, $number: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      reviewThreads(first: 100) { nodes { id isResolved path line comments(first: 50) { nodes { ${authored} diffHunk } } } }
      comments(last: 100) { nodes { ${authored} at: createdAt } }
      reviews(last: 100) { nodes { ${authored} at: submittedAt } }
    }
  }
}`;

interface Nodes<Node> {
  nodes: Node[];
}

interface RevisionPullRequestsData {
  repository: { pullRequests: Nodes<{ number: number; headRefName: string; isCrossRepository: boolean; comments: Nodes<{ body: string }> }> };
}

interface FeedbackData {
  repository: {
    pullRequest: {
      reviewThreads: Nodes<{
        id: string;
        isResolved: boolean;
        path: string;
        line: number | null;
        comments: Nodes<AuthoredComment & { diffHunk: string }>;
      }>;
      comments: Nodes<AuthoredComment>;
      reviews: Nodes<AuthoredComment>;
    };
  };
}

function openIssue(number: number): Issue | undefined {
  const issues: RestIssue[] = JSON.parse(gh("api", "--paginate", "--slurp", `repos/${repo}/issues?state=open&per_page=100`)).flat();
  const issue = issues.find((issue) => issue.number === number && !issue.pull_request);
  return issue && toIssue(issue);
}

function revisionPullRequests(): RevisionPullRequest[] {
  const data = graphql<RevisionPullRequestsData>(revisionPullRequestsQuery, { owner, name, label: readyForAgent });
  return data.repository.pullRequests.nodes.flatMap((pullRequest) => {
    const issueNumber = pullRequest.headRefName.match(issueBranchPattern)?.[1];
    const issue = issueNumber && !pullRequest.isCrossRepository ? openIssue(Number(issueNumber)) : undefined;
    if (!issue) return [];
    const revision = revisionNumber(pullRequest.comments.nodes.map((comment) => comment.body));
    return [{ number: pullRequest.number, branch: pullRequest.headRefName, issue, revision }];
  });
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

  async revisionPullRequests() {
    return revisionPullRequests();
  },

  async reviewComments(pullRequest) {
    const { reviewThreads, comments, reviews } = graphql<FeedbackData>(feedbackQuery, { owner, name, number: pullRequest }).repository.pullRequest;
    return openFeedback({
      threads: reviewThreads.nodes.map((thread) => ({ ...thread, diffHunk: thread.comments.nodes[0]?.diffHunk ?? "", comments: thread.comments.nodes })),
      comments: comments.nodes,
      reviews: reviews.nodes,
    });
  },

  async replyInThread(thread, body) {
    graphql(
      `mutation($thread: ID!, $body: String!) { addPullRequestReviewThreadReply(input: { pullRequestReviewThreadId: $thread, body: $body }) { comment { id } } }`,
      { thread, body },
    );
  },

  async resolveThread(thread) {
    graphql(`mutation($thread: ID!) { resolveReviewThread(input: { threadId: $thread }) { thread { id } } }`, { thread });
  },

  async pushBranch(branch) {
    hostGitWithGitHub("push", repoUrl, `refs/heads/${branch}:refs/heads/${branch}`);
  },

  async openPullRequest({ branch, title, body, label }) {
    return gh("pr", "create", "-R", repo, "--base", "main", "--head", branch, "--title", title, "--body", body, "--label", label).trim();
  },

  async comment(number, body) {
    gh("issue", "comment", String(number), "-R", repo, "--body", body);
  },

  async relabel(number, { remove, add }) {
    gh("issue", "edit", String(number), "-R", repo, "--remove-label", remove, ...(add ? ["--add-label", add] : []));
  },
};
