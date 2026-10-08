import assert from "node:assert/strict";
import { describe, test } from "node:test";
import type { Issue, LinkedIssue } from "./afk-loop.js";
import { implementerPrompt } from "./implementer-prompt.js";

describe("implementerPrompt", () => {
  test("reads the glossary, and the glossary map when it exists", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /Read GLOSSARY\.md and use its vocabulary; if GLOSSARY-MAP\.md exists, follow it to the context you change\./);
    assert.ok(!prompt.includes("CONTEXT"));
  });

  test("a first run carries no host feedback", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.ok(!prompt.includes("<host-feedback>"));
  });

  test("an issue's linked issues follow it", () => {
    const sut = makeSUT();

    const prompt = sut.prompt(undefined, [{ number: 224, title: "Verify the stack", body: "Catalog", comments: [] }]);

    assert.match(prompt, /<\/issue>\n\n<linked-issue number="224">\n# Verify the stack\n\nCatalog\n<\/linked-issue>/);
  });

  test("the issue is worked through the tdd skill", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /Invoke the `mattpocock-skills:tdd` skill with the Skill tool/);
  });

  test("names both platforms' coding standards, to follow by the folder changed", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(
      prompt,
      /Follow the coding standards for the folder you change \(docs\/agents\/coding-standards-ios\.md for `ios\/`, docs\/agents\/coding-standards-android\.md for `android\/`\)/,
    );
  });

  test("the agent builds and tests in the Sandbox, and the loop's Test run decides", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /for `ios\/`, run `xcodebuild` on the iPhone 17 simulator; for `android\/`, run `\.\/gradlew/);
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
  return {
    prompt: (feedback?: string, linkedIssues?: LinkedIssue[]) => implementerPrompt("knn90/DailyQuest", { ...issue, linkedIssues }, "issue/7-fix-streak", feedback),
  };
}
