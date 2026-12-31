import { gh, statusMarker } from "../shared/gh.js";
import { required, setOutputs } from "../shared/run.js";
import { branchFor, refusals } from "./readiness.js";

const number = required("ISSUE_NUMBER");
const json = (args: string[]) => JSON.parse(gh(args));
const allPages = (path: string) => json(["api", "--paginate", "--slurp", path]).flat();

const reasons = refusals({
  number: Number(number),
  body: json(["issue", "view", number, "--json", "body"]).body ?? "",
  subIssues: allPages(`repos/{owner}/{repo}/issues/${number}/sub_issues`),
  blockers: allPages(`repos/{owner}/{repo}/issues/${number}/dependencies/blocked_by`),
  openPullRequests: json(["pr", "list", "--state", "open", "--limit", "200", "--json", "number,body"]),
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
  gh(["issue", "edit", number, "--remove-label", "agent:implement,ready-for-agent,agent:blocked", "--add-label", "agent:in-progress"]);
  setOutputs({ go: "true", branch: branchFor(number, required("ISSUE_TITLE")) });
}
