import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { addLabel, gh } from "../shared/gh.js";
import { fail, outputDir, readText, required, writeText } from "../shared/run.js";
import type { IssueSnapshot } from "./issue-context.js";

const number = required("ISSUE_NUMBER");
const issue: IssueSnapshot = JSON.parse(readText("issue.json"));
const agentBodyFile = join(required("AGENT_OUTPUT"), "pr-body.md");
const agentBody = existsSync(agentBodyFile) ? readFileSync(agentBodyFile, "utf8").trim() : "";
if (!agentBody) fail("agent wrote no PR body");

writeText("pr-body-full.md", `Closes #${number}.\n\n${agentBody}\n`);
const url = gh([
  "pr", "create", "--draft",
  "--base", required("BASE_BRANCH"),
  "--head", required("BRANCH"),
  "--title", `[#${number}] - ${issue.title}`.slice(0, 256),
  "--body-file", join(outputDir(), "pr-body-full.md"),
]).trim().split("\n").at(-1);
const pullRequestNumber = url?.split("/").at(-1);
if (!pullRequestNumber) fail("gh pr create printed no PR URL");
addLabel(pullRequestNumber ?? "", "agent:review");
