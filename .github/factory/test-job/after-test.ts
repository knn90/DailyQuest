import { readFileSync } from "node:fs";
import { gh, statusMarker } from "../shared/gh.js";
import { type Job, jobsOfRun, neverGotRunner } from "../shared/jobs.js";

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

const resultJob = "Test";
const maxTries = 3;

const eventPath = process.env.GITHUB_EVENT_PATH;
if (!eventPath) throw new Error("GITHUB_EVENT_PATH is not set");
const run: TestRun = JSON.parse(readFileSync(eventPath, "utf8")).workflow_run;

const failed = (job: Job) => ["failure", "timed_out", "cancelled"].includes(job.conclusion) && !neverGotRunner(job);

const verdict = (jobs: Job[]): "red" | "no-mac" | "other" => {
  if (run.conclusion === "startup_failure") return "red";
  const platformJobs = jobs.filter((job) => job.name !== resultJob);
  if (platformJobs.some(failed)) return "red";
  if (platformJobs.some(neverGotRunner)) return run.conclusion === "failure" ? "no-mac" : "other";
  return jobs.some(failed) ? "red" : "other";
};

const openPullRequest = (): { number: number; headRefOid: string } | undefined =>
  JSON.parse(gh(["pr", "list", "--head", run.head_branch, "--state", "open", "--json", "number,headRefOid"]))[0];

const comment = (pullRequest: number, text: string) =>
  gh(["pr", "comment", String(pullRequest), "--body", `${text} on ${run.head_sha.slice(0, 7)}: ${run.html_url}\n\n${statusMarker}`]);

const isOurs = run.head_repository.full_name === run.repository.full_name;
const pullRequest = run.conclusion !== "success" && isOurs ? openPullRequest() : undefined;

if (pullRequest?.headRefOid === run.head_sha) {
  const outcome = verdict(jobsOfRun(run.id, run.run_attempt));
  if (outcome === "red" && run.head_branch.startsWith("agent/")) {
    gh(["api", "--method", "POST", `repos/{owner}/{repo}/issues/${pullRequest.number}/labels`, "-f", "labels[]=agent:blocked"]);
    comment(pullRequest.number, "Tests failed");
  }
  if (outcome === "no-mac" && run.run_attempt < maxTries) gh(["run", "rerun", String(run.id), "--failed"]);
  if (outcome === "no-mac" && run.run_attempt === maxTries) comment(pullRequest.number, `No Mac available after ${maxTries} tries`);
}
