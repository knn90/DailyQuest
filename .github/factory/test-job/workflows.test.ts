import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";
import { jobNames } from "./verdict.js";

const workflow = (file: string) => readFileSync(new URL(`../../workflows/${file}`, import.meta.url), "utf8");
const section = (text: string, key: string) =>
  text.match(new RegExp(`^${key}:\\n((?:(?:  .*)?\\n)+)`, "m"))?.[1].replace(/\n+$/, "\n") ?? "";
const jobs = (text: string) =>
  Object.fromEntries(
    section(text, "jobs")
      .split(/^(?=  [\w-]+:$)/m)
      .filter((job) => job.trim())
      .map((job) => [job.match(/^  ([\w-]+):/)?.[1] ?? "", job]),
  );

describe("test.yml", () => {
  const text = workflow("test.yml");
  const byId = jobs(text);

  test("reports one check named Test on every PR, docs-only too, after every other job", () => {
    assert.equal(section(text, "on"), "  pull_request:\n");
    assert.match(text, /^name: Test$/m);
    const named = Object.values(byId).filter((job) => /^    name: Test$/m.test(job));
    assert.equal(named.length, 1);
    assert.match(named[0] ?? "", /^    if: always\(\)$/m);
    const needs = named[0]?.match(/^    needs: \[(.*)\]$/m)?.[1].split(", ") ?? [];
    assert.deepEqual(needs.sort(), Object.keys(byId).filter((id) => byId[id] !== named[0]).sort());
  });

  test("tests iOS on a Mac, and Android and the Factory scripts on Linux", () => {
    assert.match(byId.ios ?? "", /runs-on: macos-26/);
    assert.match(byId.android ?? "", /runs-on: ubuntu-latest/);
    assert.match(byId.factory ?? "", /runs-on: ubuntu-latest/);
  });

  test("fails when a piped step fails, so no platform is skipped silently", () => {
    assert.equal(section(text, "defaults"), "  run:\n    shell: bash\n");
  });

  test("names each job as the Test job's reasons expect", () => {
    for (const name of jobNames) assert.match(text, new RegExp(`^    name: ${name}$`, "m"));
  });

  test("has no secrets, a read-only token, no credential in the checkout and a 10-minute limit on every job but iOS, which gets 20", () => {
    assert.doesNotMatch(text, /secrets\./);
    assert.doesNotMatch(text, /write/);
    assert.equal(section(text, "permissions"), "  contents: read\n");
    for (const [id, job] of Object.entries(byId)) {
      if (id === "test") continue;
      assert.doesNotMatch(job, /permissions:|GH_TOKEN|GITHUB_TOKEN|github\.token/);
    }
    assert.match(byId.test ?? "", /^    permissions:\n      actions: read\n      contents: read\n/m);
    assert.doesNotMatch(text, /persist-credentials: true/);
    assert.equal(text.match(/actions\/checkout/g)?.length, text.match(/persist-credentials: false/g)?.length);
    for (const [id, job] of Object.entries(byId)) assert.match(job, new RegExp(`^    timeout-minutes: ${id === "ios" ? 20 : 10}$`, "m"));
  });
});

describe("after-test.yml", () => {
  const text = workflow("after-test.yml");
  const steps = jobs(text)["after-test"] ?? "";

  test("runs after Test, in its own workflow, from main, without running the PR's code", () => {
    assert.match(section(text, "on"), /workflow_run:\n    workflows: \[Test\]/);
    assert.doesNotMatch(text, /head_sha|head_branch\s*}}|ref:/);
    assert.equal(text.match(/actions\/checkout/g)?.length, 1);
    assert.match(steps, /uses: actions\/checkout@v7\n        with:\n          persist-credentials: false\n/);
  });

  test("decides with GitHub's read-only token, then retries and labels with an App token, so the retried run starts After Test again", () => {
    assert.match(steps, /- name: Decide\n        id: decide\n        env:\n          GH_TOKEN: \$\{\{ github\.token \}\}\n/);
    assert.match(
      steps,
      /- name: Get the Factory token\n        if: steps\.decide\.outputs\.action != 'none'\n        id: token\n        uses: actions\/create-github-app-token@v3\n        with:\n          app-id: \$\{\{ vars\.FACTORY_APP_ID \}\}\n          private-key: \$\{\{ secrets\.FACTORY_APP_PRIVATE_KEY \}\}\n/,
    );
    assert.match(steps, /- name: Retry or block\n        if: steps\.decide\.outputs\.action != 'none'\n        env:\n          GH_TOKEN: \$\{\{ steps\.token\.outputs\.token \}\}\n/);
    assert.equal(steps.match(/github\.token/g)?.length, 1);
    assert.doesNotMatch(text, /GITHUB_TOKEN|FACTORY_PAT/);
    assert.deepEqual(text.match(/secrets\.[A-Z_]+/g), ["secrets.FACTORY_APP_PRIVATE_KEY"]);
    const order = ["./.github/factory/setup", "name: Decide", "create-github-app-token", "name: Retry or block"].map((step) => steps.indexOf(step));
    assert.deepEqual([...order].sort((a, b) => a - b), order);
  });

  test("may read runs and PRs with GitHub's token; only the App token reruns, labels and comments", () => {
    assert.match(steps, /          permission-actions: write\n          permission-issues: write\n          permission-pull-requests: write\n(?!          permission-)/);
    assert.equal(section(text, "permissions"), "  actions: read\n  contents: read\n  pull-requests: read\n");
    assert.doesNotMatch(text, /^    permissions:/m);
  });
});
