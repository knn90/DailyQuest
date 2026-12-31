import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { agentPolicy } from "./agent-policy.js";

const policy = agentPolicy("/tmp/factory-output");
const { allow, deny } = policy.permissions;

describe("agentPolicy", () => {
  test("ignores permission rules from the repo, which the agent can edit", () => {
    assert.equal(policy.allowManagedPermissionRulesOnly, true);
  });

  test("keeps the agent off the web and off GitHub", () => {
    for (const rule of ["WebFetch", "WebSearch", "Bash(gh:*)", "Bash(curl:*)", "Bash(wget:*)", "Bash(git push:*)", "Bash(sudo:*)"]) assert.ok(deny.includes(rule), rule);
    for (const rule of allow) assert.doesNotMatch(rule, /^(WebFetch|WebSearch|Bash\(gh|Bash\(curl|Bash\(git push|Bash\(sudo)|^Bash$/);
  });

  test("lets the agent edit, commit, build and test both apps", () => {
    for (const rule of ["Read", "Edit", "Write", "Skill", "Bash(git commit:*)", "Bash(xcodebuild:*)", "Bash(xcrun:*)", "Bash(./gradlew:*)", "Bash(.claude/skills/verify-dailyquest/scripts/dq:*)"]) assert.ok(allow.includes(rule), rule);
  });

  test("lets the agent write its PR body outside the repo", () => {
    assert.deepEqual(policy.permissions.additionalDirectories, ["/tmp/factory-output"]);
  });
});
