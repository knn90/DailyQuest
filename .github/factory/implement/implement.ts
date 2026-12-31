import { join } from "node:path";
import * as sandcastle from "@ai-hero/sandcastle";
import { noSandbox } from "@ai-hero/sandcastle/sandboxes/no-sandbox";
import { fail, outputDir, readText, required } from "../shared/run.js";

const issueNumber = required("ISSUE_NUMBER");

try {
  await sandcastle.run({
    name: `implement-#${issueNumber}`,
    agent: sandcastle.claudeCode("claude-opus-5-6", { env: { CLAUDE_CODE_OAUTH_TOKEN: required("CLAUDE_CODE_OAUTH_TOKEN") } }),
    sandbox: noSandbox(),
    logging: { type: "stdout" },
    promptFile: join(import.meta.dirname, "prompt.md"),
    promptArgs: {
      ISSUE_NUMBER: issueNumber,
      ISSUE_TITLE: required("ISSUE_TITLE"),
      BRANCH: required("BRANCH"),
      BASE_BRANCH: required("BASE_BRANCH"),
      PR_BODY: join(outputDir(), "pr-body.md"),
      ISSUE_CONTEXT: readText("issue.md"),
    },
  });
} catch (error) {
  fail(error instanceof Error ? error.message : String(error));
}
