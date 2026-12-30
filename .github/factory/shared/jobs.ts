import { gh } from "./gh.js";

export interface Job {
  readonly name: string;
  readonly conclusion: string;
  readonly runner_id: number | null;
}

export const neverGotRunner = (job: Job) => job.conclusion === "cancelled" && !job.runner_id;

export const jobsOfRun = (runId: string | number, attempt: string | number): Job[] =>
  JSON.parse(gh(["api", `repos/{owner}/{repo}/actions/runs/${runId}/attempts/${attempt}/jobs`])).jobs;
