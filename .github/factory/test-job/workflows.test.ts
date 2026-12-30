import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";

const workflow = (file: string) => readFileSync(new URL(`../../workflows/${file}`, import.meta.url), "utf8");
const section = (text: string, key: string) => text.match(new RegExp(`^${key}:\\n((?:(?:  .*)?\\n)+)`, "m"))?.[1].replace(/\n+$/, "\n") ?? "";

describe("test.yml", () => {
  const text = workflow("test.yml");

  test("reports one check named Test on every PR, docs-only too", () => {
    assert.equal(section(text, "on"), "  pull_request:\n");
    assert.match(text, /^name: Test$/m);
    assert.equal(section(text, "jobs").match(/^  [\w-]+:$/gm)?.length, 1);
    assert.match(text, /^    name: Test$/m);
  });

  test("fails when a piped step fails, so no platform is skipped silently", () => {
    assert.equal(section(text, "defaults"), "  run:\n    shell: bash\n");
  });

  test("has no secrets, a read-only token, no credential in the checkout and a 10-minute limit", () => {
    assert.doesNotMatch(text, /secrets\./);
    assert.doesNotMatch(text, /GH_TOKEN|GITHUB_TOKEN|github\.token/);
    assert.equal(section(text, "permissions"), "  contents: read\n");
    assert.doesNotMatch(text, /^    permissions:/m);
    assert.match(text, /persist-credentials: false/);
    assert.match(text, /^    timeout-minutes: 10$/m);
  });
});

describe("block-red-factory-pr.yml", () => {
  const text = workflow("block-red-factory-pr.yml");

  test("runs after Test, in its own workflow, without running the PR's code", () => {
    assert.match(section(text, "on"), /workflow_run:\n    workflows: \[Test\]/);
    assert.doesNotMatch(text, /head_sha|head_branch\s*}}|ref:/);
    assert.doesNotMatch(text, /secrets\./);
  });
});
