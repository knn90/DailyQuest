import { readFileSync } from "node:fs";
import { gh, statusMarker } from "../shared/gh.js";

interface TestRun {
  readonly conclusion: string;
  readonly head_branch: string;
  readonly head_sha: string;
  readonly html_url: string;
  readonly repository: { readonly full_name: string };
  readonly head_repository: { readonly full_name: string };
}

const redConclusions = ["failure", "timed_out", "cancelled", "startup_failure"];

const eventPath = process.env.GITHUB_EVENT_PATH;
if (!eventPath) throw new Error("GITHUB_EVENT_PATH is not set");
const run: TestRun = JSON.parse(readFileSync(eventPath, "utf8")).workflow_run;

const isFactoryPullRequest =
  run.head_branch.startsWith("agent/") && run.head_repository.full_name === run.repository.full_name;

const openPullRequest = (): { number: number; headRefOid: string } | undefined =>
  JSON.parse(gh(["pr", "list", "--head", run.head_branch, "--state", "open", "--json", "number,headRefOid"]))[0];

const pullRequest = redConclusions.includes(run.conclusion) && isFactoryPullRequest ? openPullRequest() : undefined;

if (pullRequest?.headRefOid === run.head_sha) {
  const number = String(pullRequest.number);
  gh(["api", "--method", "POST", `repos/{owner}/{repo}/issues/${number}/labels`, "-f", "labels[]=agent:blocked"]);
  gh(["pr", "comment", number, "--body", `Tests failed on ${run.head_sha.slice(0, 7)}: ${run.html_url}\n\n${statusMarker}`]);
}
