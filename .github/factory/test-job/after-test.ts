import { gh } from "../shared/gh.js";
import { type Job, jobsOfRun, neverGotRunner } from "../shared/jobs.js";
import { setOutputs } from "../shared/run.js";
import { type Act, type Action, maxTries, testRun } from "./test-run.js";

const resultJob = "Test";
const run = testRun();

const failed = (job: Job) => ["failure", "timed_out", "cancelled"].includes(job.conclusion) && !neverGotRunner(job);

const verdict = (jobs: Job[]): "red" | "no-mac" | "other" => {
  if (run.conclusion === "startup_failure") return "red";
  const platformJobs = jobs.filter((job) => job.name !== resultJob);
  if (platformJobs.some(failed)) return "red";
  if (platformJobs.some(neverGotRunner)) return run.conclusion === "failure" ? "no-mac" : "other";
  return jobs.some(failed) ? "red" : "other";
};

interface PullRequest {
  readonly number: number;
  readonly headRefOid: string;
  readonly isCrossRepository: boolean;
}

const openPullRequest = (): PullRequest | undefined =>
  JSON.parse(gh(["pr", "list", "--head", run.head_branch, "--state", "open", "--json", "number,headRefOid,isCrossRepository"]))
    .find((pullRequest: PullRequest) => !pullRequest.isCrossRepository);

const action = (): { action: Action; pull_request: string } => {
  const none: { action: Action; pull_request: string } = { action: "none", pull_request: "" };
  const isOurs = run.head_repository.full_name === run.repository.full_name;
  const pullRequest = run.conclusion !== "success" && isOurs ? openPullRequest() : undefined;
  if (pullRequest?.headRefOid !== run.head_sha) return none;
  const outcome = verdict(jobsOfRun(run.id, run.run_attempt));
  const on = (name: Act) => ({ action: name, pull_request: String(pullRequest.number) });
  if (outcome === "red" && run.head_branch.startsWith("agent/")) return on("block");
  if (outcome === "no-mac" && run.run_attempt < maxTries) return on("rerun");
  if (outcome === "no-mac" && run.run_attempt === maxTries) return on("give-up");
  return none;
};

setOutputs(action());
