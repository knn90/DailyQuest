import { randomBytes } from "node:crypto";
import { join } from "node:path";
import * as sandcastle from "@ai-hero/sandcastle";
import { noSandbox } from "@ai-hero/sandcastle/sandboxes/no-sandbox";
import { fail, outputDir, readText, required } from "../shared/run.js";
import { fence, type IssueSnapshot } from "./issue-context.js";

const number = required("ISSUE_NUMBER");
const issue: IssueSnapshot = JSON.parse(readText("issue.json"));
const issueTag = `issue-${randomBytes(8).toString("hex")}`;

try {
  await sandcastle.run({
    name: `implement-#${number}`,
    agent: sandcastle.claudeCode("claude-opus-5-5", {
      permissionMode: "dontAsk",
      env: { CLAUDE_CODE_OAUTH_TOKEN: required("CLAUDE_CODE_OAUTH_TOKEN"), CLAUDE_CODE_SUBPROCESS_ENV_SCRUB: "1" },
    }),
    sandbox: noSandbox(),
    logging: { type: "stdout" },
    promptFile: join(import.meta.dirname, "prompt.md"),
    promptArgs: {
      ISSUE_NUMBER: number,
      ISSUE_TAG: issueTag,
      BRANCH: required("BRANCH"),
      BASE_BRANCH: required("BASE_BRANCH"),
      PR_BODY: join(outputDir(), "pr-body.md"),
      ISSUE_CONTEXT: fence(issue.text, issueTag),
    },
  });
} catch (error) {
  fail(error instanceof Error ? error.message : String(error));
}
