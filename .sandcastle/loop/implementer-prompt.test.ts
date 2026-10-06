import assert from "node:assert/strict";
import { describe, test } from "node:test";
import type { Issue } from "./afk-loop.js";
import { implementerPrompt } from "./implementer-prompt.js";

describe("implementerPrompt", () => {
  test("a first run carries no host feedback", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.ok(!prompt.includes("<host-feedback>"));
  });

  test("the issue is worked through the tdd skill", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /Invoke the `mattpocock-skills:tdd` skill with the Skill tool/);
  });

  test("the agent builds and tests in the Sandbox, and the loop's Test run decides", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /run `xcodebuild` on the iPhone 17 simulator/);
    assert.match(prompt, /The loop's Test run follows your run and decides/);
    assert.ok(!prompt.includes("container"));
  });

  test("host feedback follows the issue and its fixes are part of done", () => {
    const sut = makeSUT();

    const prompt = sut.prompt("error: boom");

    assert.ok(prompt.indexOf("</issue>") < prompt.indexOf("<host-feedback>\nerror: boom\n</host-feedback>"));
    assert.ok(prompt.indexOf("</host-feedback>") < prompt.indexOf("How to work:"));
    assert.match(prompt, /Done means[^\n]*every failure in <host-feedback> is fixed/);
  });
});

// MARK: - Helpers

function makeSUT() {
  const issue: Issue = { number: 7, title: "Fix streak", body: "Body", labels: [], openBlockers: 0 };
  return { prompt: (feedback?: string) => implementerPrompt(issue, "issue/7-fix-streak", feedback) };
}
