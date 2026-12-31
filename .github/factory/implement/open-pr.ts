import { existsSync } from "node:fs";
import { join } from "node:path";
import { gh } from "../shared/gh.js";
import { fail, outputDir, readText, required, writeText } from "../shared/run.js";

const number = required("ISSUE_NUMBER");
const agentBody = existsSync(join(outputDir(), "pr-body.md")) ? readText("pr-body.md").trim() : "";
if (!agentBody) fail("agent wrote no PR body");

writeText("pr-body-full.md", `Closes #${number}.\n\n${agentBody}\n`);
const url = gh([
  "pr", "create", "--draft",
  "--base", required("BASE_BRANCH"),
  "--head", required("BRANCH"),
  "--title", `[#${number}] - ${required("ISSUE_TITLE")}`.slice(0, 256),
  "--body-file", join(outputDir(), "pr-body-full.md"),
]).trim().split("\n").at(-1) ?? "";
gh(["pr", "edit", url, "--add-label", "agent:review"]);
