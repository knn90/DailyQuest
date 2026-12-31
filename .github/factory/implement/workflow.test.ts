import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";
import { parse } from "yaml";

interface Step {
  readonly name?: string;
  readonly uses?: string;
  readonly if?: string;
  readonly run?: string;
  readonly with?: Record<string, unknown>;
  readonly env?: Record<string, string>;
  readonly "timeout-minutes"?: number;
}

interface Job {
  readonly "runs-on": string;
  readonly needs?: string | string[];
  readonly if?: string;
  readonly "timeout-minutes": number;
  readonly env?: Record<string, string>;
  readonly outputs?: Record<string, string>;
  readonly permissions?: unknown;
  readonly steps: Step[];
}

const text = readFileSync(new URL("../../workflows/agent-implement.yml", import.meta.url), "utf8");
const workflow = parse(text);
const jobs: Record<string, Job> = workflow.jobs;
const { start, build, publish, finish } = jobs as Record<"start" | "build" | "publish" | "finish", Job>;
const step = (job: Job, name: string) => job.steps.find((s) => s.name === name) ?? assert.fail(`no step ${name}`);
const secretsIn = (value: unknown) => JSON.stringify(value).match(/secrets\.[A-Z_]+/g) ?? [];
const go = "needs.start.outputs.go == 'true'";
const appToken = (job: Job) => job.steps.find((s) => s.uses?.startsWith("actions/create-github-app-token@")) ?? assert.fail("no App token");

describe("agent-implement.yml", () => {
  test("starts on agent:implement only", () => {
    assert.deepEqual(workflow.on, { issues: { types: ["labeled"] } });
    assert.equal(start.if, "github.event.label.name == 'agent:implement'");
  });

  test("tells start who added the label", () => {
    assert.equal(step(start, "Refuse or start").env?.LABELLER, "${{ github.event.sender.login }}");
  });

  test("has four jobs: start, build, publish, finish", () => {
    assert.deepEqual(Object.keys(jobs), ["start", "build", "publish", "finish"]);
  });

  test("refuses on Linux, before any Mac or Claude use", () => {
    assert.equal(start["runs-on"], "ubuntu-latest");
    assert.doesNotMatch(JSON.stringify(start), /claude|CLAUDE/);
  });

  test("skips the build, and every Claude step, after a refusal", () => {
    assert.equal(build.needs, "start");
    assert.equal(build.if, go);
    for (const [name, job] of Object.entries(jobs)) {
      if (name !== "build") assert.doesNotMatch(JSON.stringify(job), /claude-code|CLAUDE_CODE_OAUTH_TOKEN|implement\.ts/, name);
    }
  });

  test("gives the build job the Claude token alone, on the agent's step, and no GitHub token", () => {
    const agent = step(build, "Build it");
    assert.deepEqual(secretsIn(build), ["secrets.CLAUDE_CODE_OAUTH_TOKEN"]);
    assert.deepEqual(agent.env?.CLAUDE_CODE_OAUTH_TOKEN, "${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}");
    assert.doesNotMatch(JSON.stringify(build), /GH_TOKEN|GITHUB_TOKEN|github\.token|token\.outputs|FACTORY_APP/);
  });

  test("locks the agent's tools down before it runs", () => {
    const names = build.steps.map((s) => s.name);
    const policy = step(build, "Restrict the agent's tools");
    assert.ok(names.indexOf("Restrict the agent's tools") < names.indexOf("Build it"));
    assert.match(policy.run ?? "", /implement\/agent-policy\.ts" \| sudo tee "\/Library\/Application Support\/ClaudeCode\/managed-settings\.json"/);
  });

  test("saves no cache from the build job, which the agent could poison", () => {
    assert.equal(build.steps.find((s) => s.uses === "./.github/factory/setup")?.with?.cache, "");
    for (const s of build.steps) {
      assert.doesNotMatch(s.uses ?? "", /actions\/cache/);
      if (s.uses !== "./.github/factory/setup") assert.equal(s.with?.cache, undefined, s.uses ?? s.name);
    }
  });

  test("leases the push on where the agent branch stood when the run started", () => {
    assert.equal(start.outputs?.lease, "${{ steps.start.outputs.lease }}");
    assert.equal(step(publish, "Push the branch").env?.LEASE, "${{ needs.start.outputs.lease }}");
  });

  test("hands the agent's work on as a bundle, uploaded however the build ends", () => {
    const upload = build.steps.find((s) => s.uses?.startsWith("actions/upload-artifact@")) ?? assert.fail();
    assert.match(step(build, "Hand off the commits").run ?? "", /implement\/hand-off\.ts/);
    assert.equal(upload.if, "always()");
    assert.equal(upload.with?.name, "build-output");
  });

  test("publishes from a fresh Linux checkout that runs none of the agent's code", () => {
    assert.equal(publish["runs-on"], "ubuntu-latest");
    assert.deepEqual(publish.needs, ["start", "build"]);
    assert.equal(publish.if, go);
    const download = publish.steps.find((s) => s.with?.name === "build-output") ?? assert.fail();
    assert.equal(download.with?.path, "${{ runner.temp }}/agent-output");
    const afterDownload = publish.steps.slice(publish.steps.indexOf(download) + 1);
    for (const s of afterDownload) assert.doesNotMatch(s.run ?? "", /agent-output\/.*\.(sh|ts|js)|bash .*agent-output|npm|npx/);
    for (const s of afterDownload.filter((s) => s.run)) assert.match(s.run ?? "", /^"\$FACTORY\/node_modules\/\.bin\/tsx" "\$FACTORY\/implement\/[a-z-]+\.ts"$/);
  });

  test("checks the agent's commits before pushing them, then opens the PR", () => {
    assert.deepEqual(publish.steps.filter((s) => s.run?.includes(".ts")).map((s) => s.name), ["Check the branch", "Push the branch", "Open the draft PR"]);
  });

  test("gives every step that talks to GitHub its own job's App token, and no other step", () => {
    const firstGitHubStep = { start: "Refuse or start", publish: "Push the branch", finish: "Finish" } as const;
    const tokens = Object.values(jobs).flatMap((job) => job.steps).filter((s) => JSON.stringify(s.env ?? {}).includes("GH_TOKEN"));
    assert.deepEqual(tokens.map((s) => s.name), ["Refuse or start", "Push the branch", "Open the draft PR", "Finish"]);
    for (const s of tokens) assert.equal(s.env?.GH_TOKEN, "${{ steps.token.outputs.token }}");
    for (const [name, first] of Object.entries(firstGitHubStep)) {
      const job = jobs[name] ?? assert.fail(`no job ${name}`);
      assert.ok(job.steps.indexOf(appToken(job)) < job.steps.indexOf(step(job, first)), name);
    }
  });

  test("mints the App token in start, publish and finish only, each with just what it needs", () => {
    const permissions = (job: Job) => Object.fromEntries(Object.entries(appToken(job).with ?? {}).filter(([key]) => key.startsWith("permission-")));
    assert.deepEqual(permissions(start), { "permission-contents": "read", "permission-issues": "write", "permission-pull-requests": "read" });
    assert.deepEqual(permissions(publish), { "permission-contents": "write", "permission-issues": "write", "permission-pull-requests": "write" });
    assert.deepEqual(permissions(finish), { "permission-issues": "write" });
    for (const job of [start, publish, finish]) {
      assert.equal(appToken(job).with?.["app-id"], "${{ vars.FACTORY_APP_ID }}");
      assert.equal(appToken(job).with?.["private-key"], "${{ secrets.FACTORY_APP_PRIVATE_KEY }}");
    }
    assert.equal(text.match(/actions\/create-github-app-token@/g)?.length, 3);
    assert.doesNotMatch(JSON.stringify(build), /create-github-app-token|FACTORY_APP/);
    assert.doesNotMatch(text, /FACTORY_PAT/);
  });

  test("commits as the App's bot user", () => {
    const run = step(build, "Create the branch").run ?? "";
    assert.match(run, /git config user\.name "dailyquest-factory\[bot\]"/);
    assert.match(run, /git config user\.email "376027921\+dailyquest-factory\[bot\]@users\.noreply\.github\.com"/);
  });

  test("keeps every token out of job-level env", () => {
    for (const job of Object.values(jobs)) assert.deepEqual(secretsIn(job.env ?? {}), []);
  });

  test("reads no write permission from the default token", () => {
    assert.deepEqual(workflow.permissions, { contents: "read" });
    for (const job of Object.values(jobs)) assert.equal(job.permissions, undefined);
  });

  test("leaves no credential in any checkout, all at the commit that triggered the run", () => {
    const checkouts = Object.values(jobs).flatMap((job) => job.steps).filter((s) => s.uses?.startsWith("actions/checkout@"));
    assert.equal(checkouts.length, 4);
    for (const s of checkouts) {
      assert.equal(s.with?.["persist-credentials"], false);
      assert.equal(s.with?.ref, "${{ github.sha }}");
    }
  });

  test("hands the label-time snapshot to the build and publish jobs", () => {
    assert.equal(start.steps.find((s) => s.uses?.startsWith("actions/upload-artifact@"))?.with?.name, "issue");
    for (const job of [build, publish]) assert.ok(job.steps.some((s) => s.with?.name === "issue"));
  });

  test("blocks the issue however the run ends, unless it was refused or never started", () => {
    assert.deepEqual(finish.needs, ["start", "build", "publish"]);
    assert.equal(finish.if, "always() && needs.start.result != 'skipped' && needs.start.outputs.go != 'false'");
    assert.equal(step(finish, "Finish").env?.RESULTS, "${{ needs.start.result }} ${{ needs.build.result }} ${{ needs.publish.result }}");
  });

  test("limits the agent's step below its job", () => {
    const agent = step(build, "Build it")["timeout-minutes"] ?? 0;
    assert.equal(agent, 30);
    assert.ok(build["timeout-minutes"] > agent);
  });
});
