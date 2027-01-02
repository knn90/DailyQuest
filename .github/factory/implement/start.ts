import { gh, ghUnlessMissing, statusMarker } from "../shared/gh.js";
import { required, setOutputs, writeText } from "../shared/run.js";
import { composeIssue, type IssueJson } from "./issue-context.js";
import { branchFor, refusals } from "./readiness.js";

const number = required("ISSUE_NUMBER");
const json = (args: string[]) => JSON.parse(gh(args));
const allPages = (path: string) => json(["api", "--paginate", "--slurp", path]).flat();

const writeRoles = ["admin", "maintain", "write"];
const access = new Map<string, boolean>();
const canWrite = (login: string): boolean => {
  if (!access.has(login)) {
    const permission = ghUnlessMissing(["api", `repos/{owner}/{repo}/collaborators/${login}/permission`]);
    access.set(login, writeRoles.includes(permission ? JSON.parse(permission).role_name : ""));
  }
  return access.get(login) ?? false;
};

const issue: IssueJson = json(["issue", "view", number, "--json", "title,body,author,comments"]);
const author = issue.author?.login ?? "";
const labeller = required("LABELLER");

const reasons = refusals({
  number: Number(number),
  author,
  authorCanWrite: canWrite(author),
  labeller,
  labellerCanWrite: canWrite(labeller),
  body: issue.body ?? "",
  subIssues: allPages(`repos/{owner}/{repo}/issues/${number}/sub_issues`),
  blockers: allPages(`repos/{owner}/{repo}/issues/${number}/dependencies/blocked_by`),
  openPullRequests: json(["pr", "list", "--state", "open", "--limit", "200", "--json", "number,body,headRefName,isCrossRepository"]),
});

if (reasons.length) {
  gh(["issue", "edit", number, "--remove-label", "agent:implement", "--add-label", "agent:blocked"]);
  const body = [
    "Refused before building:",
    ...reasons.map((reason) => `- ${reason}`),
    "",
    `Fix it, then re-add \`agent:implement\`. Run: ${required("RUN_URL")}`,
    "",
    statusMarker,
  ].join("\n");
  gh(["issue", "comment", number, "--body", body]);
  setOutputs({ go: "false" });
} else {
  const snapshot = composeIssue(issue, canWrite);
  const branch = branchFor(number, snapshot.title);
  const existing = ghUnlessMissing(["api", `repos/{owner}/{repo}/git/ref/heads/${branch}`]);
  gh(["api", "--method", "PUT", `repos/{owner}/{repo}/issues/${number}/lock`]);
  gh(["issue", "edit", number, "--remove-label", "agent:implement,ready-for-agent,agent:blocked", "--add-label", "agent:in-progress"]);
  writeText("issue.json", JSON.stringify(snapshot));
  setOutputs({ go: "true", branch, lease: existing ? JSON.parse(existing).object.sha : "" });
}
