import { readFileSync } from "node:fs";
import { required } from "../shared/run.js";

export interface TestRun {
  readonly id: number;
  readonly run_attempt: number;
  readonly conclusion: string;
  readonly head_branch: string;
  readonly head_sha: string;
  readonly html_url: string;
  readonly repository: { readonly full_name: string };
  readonly head_repository: { readonly full_name: string };
}

export const testRun = (): TestRun => JSON.parse(readFileSync(required("GITHUB_EVENT_PATH"), "utf8")).workflow_run;

export const maxTries = 3;

export type Act = "block" | "rerun" | "give-up";

export type Action = Act | "none";
