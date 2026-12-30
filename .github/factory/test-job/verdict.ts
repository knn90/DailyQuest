import { type Job, neverGotRunner } from "../shared/jobs.js";
import { allPlatforms } from "./platforms.js";

export type Needs = Record<string, { readonly result: string; readonly outputs?: Record<string, string> }>;

const jobs: Record<string, { readonly name: string; readonly runner: string }> = {
  changes: { name: "Choose platforms", runner: "Linux" },
  ios: { name: "iOS", runner: "Mac" },
  android: { name: "Android", runner: "Linux" },
  factory: { name: "Factory scripts", runner: "Linux" },
};

export const jobNames = Object.values(jobs).map((job) => job.name);

export const failedJobs = (needs: Needs): string[] => {
  const changes = needs.changes;
  if (changes?.result !== "success") return ["changes"];
  return allPlatforms.filter((platform) => changes.outputs?.[platform] === "true" && needs[platform]?.result !== "success");
};

const reason = (id: string, job: Job | undefined) => {
  if (!job || job.conclusion === "skipped") return "did not run";
  if (neverGotRunner(job)) return `no ${jobs[id]?.runner} runner acquired`;
  if (job.conclusion === "cancelled") return "timed out or cancelled";
  return "tests failed";
};

export const whyFailed = (failed: readonly string[], ran: readonly Job[]): string[] =>
  failed.map((id) => `${id}: ${reason(id, ran.find((job) => job.name === jobs[id]?.name))}`);
