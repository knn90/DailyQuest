import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";

const text = readFileSync(new URL("../../workflows/agent-implement.yml", import.meta.url), "utf8");
const [head = "", ...steps] = text.split(/^(?=      - (?:name|uses): )/m);
const named = (name: string) => steps.find((step) => step.startsWith(`      - name: ${name}\n`)) ?? "";
const agentStep = named("Build it");
const afterAgent = steps.slice(steps.indexOf(agentStep) + 1);

describe("agent-implement.yml", () => {
  test("starts on agent:implement only", () => {
    assert.match(text, /^on:\n  issues:\n    types: \[labeled\]\n/m);
    assert.match(head, /^    if: github\.event\.label\.name == 'agent:implement'$/m);
  });

  test("gives the Claude token to the agent's step alone, and that step no GitHub token", () => {
    assert.match(agentStep, /CLAUDE_CODE_OAUTH_TOKEN: \$\{\{ secrets\.CLAUDE_CODE_OAUTH_TOKEN \}\}/);
    assert.doesNotMatch(agentStep, /GH_TOKEN|GITHUB_TOKEN|github\.token|FACTORY_PAT/);
    assert.deepEqual(steps.filter((step) => step.includes("CLAUDE_CODE_OAUTH_TOKEN")), [agentStep]);
  });

  test("keeps every token out of the job's own env", () => {
    assert.doesNotMatch(head, /GH_TOKEN|GITHUB_TOKEN|github\.token|secrets\./);
  });

  test("gives every step that talks to GitHub the Factory token", () => {
    const callsGitHub = steps.filter((step) => /implement\/(start|read-issue|open-pr|finish)\.ts|git .*push/.test(step));

    assert.equal(callsGitHub.length, 5);
    for (const step of callsGitHub) assert.match(step, /GH_TOKEN: \$\{\{ secrets\.FACTORY_PAT \}\}/);
    assert.equal(text.match(/secrets\.FACTORY_PAT/g)?.length, callsGitHub.length);
  });

  test("reads no write permission from the default token", () => {
    assert.match(text, /^permissions:\n  contents: read\n\n/m);
    assert.doesNotMatch(text, /^ +permissions:/m);
  });

  test("leaves no credential in the checkout", () => {
    assert.equal(text.match(/actions\/checkout/g)?.length, 1);
    assert.match(text, /persist-credentials: false/);
  });

  test("checks the branch before pushing, with scripts the agent couldn't edit", () => {
    const check = named("Check the branch");
    const push = named("Push the branch");

    assert.ok(steps.indexOf(agentStep) < steps.indexOf(check) && steps.indexOf(check) < steps.indexOf(push));
    assert.doesNotMatch(push, /^        if: .*(always|failure|cancelled)\(\)/m);
    assert.match(check, /BASE_SHA: \$\{\{ steps\.branch\.outputs\.base \}\}/);
    assert.match(named("Create the branch"), /echo "base=\$\(git rev-parse HEAD\)" >> "\$GITHUB_OUTPUT"/);
    for (const step of afterAgent.filter((step) => step.includes(".ts"))) assert.match(step, /\$\{?FACTORY(:-\.github\/factory)?\}?\/implement\//);
  });

  test("blocks the issue however the run ends, unless it was refused", () => {
    assert.match(named("Finish"), /^        if: always\(\) && steps\.start\.outputs\.go != 'false'$/m);
    assert.match(named("Finish"), /JOB_STATUS: \$\{\{ job\.status \}\}/);
  });

  test("limits the agent's step below the job", () => {
    const step = Number(agentStep.match(/timeout-minutes: (\d+)/)?.[1]);
    const job = Number(head.match(/^    timeout-minutes: (\d+)$/m)?.[1]);

    assert.equal(step, 30);
    assert.ok(job > step);
  });
});
