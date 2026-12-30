import { readFileSync } from "node:fs";
import { gh, statusMarker } from "../shared/gh.js";

interface TestRun {
  readonly id: number;
  readonly run_attempt: number;
  readonly conclusion: string;
  readonly head_branch: string;
  readonly head_sha: string;
  readonly html_url: string;
  readonly repository: { readonly full_name: string };
  readonly head_repository: { readonly full_name: string };
}

interface Job {
  readonly name: string;
  readonly conclusion: string;
  readonly runner_id: number;
}

const resultJob = "Test";
const maxTries = 3;

const eventPath = process.env.GITHUB_EVENT_PATH;
if (!eventPath) throw new Error("GITHUB_EVENT_PATH is not set");
const run: TestRun = JSON.parse(readFileSync(eventPath, "utf8")).workflow_run;

const neverGotRunner = (job: Job) => job.conclusion === "cancelled" && job.runner_id === 0;
const failedForReal = (job: Job) =>
  job.name !== resultJob && ["failure", "timed_out", "cancelled"].includes(job.conclusion) && !neverGotRunner(job);

const jobs = (): Job[] =>
  JSON.parse(gh(["api", `repos/{owner}/{repo}/actions/runs/${run.id}/attempts/${run.run_attempt}/jobs`])).jobs;

const openPullRequest = (): { number: number; headRefOid: string } | undefined =>
  JSON.parse(gh(["pr", "list", "--head", run.head_branch, "--state", "open", "--json", "number,headRefOid"]))[0];

const comment = (number: string, text: string) =>
  gh(["pr", "comment", number, "--body", `${text}\n\n${statusMarker}`]);

const isOurs = run.head_repository.full_name === run.repository.full_name;
const pullRequest = run.conclusion !== "success" && isOurs ? openPullRequest() : undefined;

if (pullRequest?.headRefOid === run.head_sha) {
  const number = String(pullRequest.number);
  const ran = jobs();
  if (ran.some(failedForReal)) {
    if (run.head_branch.startsWith("agent/")) {
      gh(["api", "--method", "POST", `repos/{owner}/{repo}/issues/${number}/labels`, "-f", "labels[]=agent:blocked"]);
      comment(number, `Tests failed on ${run.head_sha.slice(0, 7)}: ${run.html_url}`);
    }
  } else if (ran.some(neverGotRunner)) {
    if (run.run_attempt < maxTries) gh(["run", "rerun", String(run.id), "--failed"]);
    else comment(number, `No Mac available after ${maxTries} tries on ${run.head_sha.slice(0, 7)}: ${run.html_url}`);
  }
}
