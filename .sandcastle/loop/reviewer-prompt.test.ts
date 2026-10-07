import assert from "node:assert/strict";
import { describe, test } from "node:test";
import type { Issue } from "./afk-loop.js";
import { hasOpenFindings, pullRequestDraft, reviewerPrompt, unfixedFindings } from "./reviewer-prompt.js";

describe("reviewerPrompt", () => {
  test("names the code-review skill and inlines its Spec, Standards and diff range", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /`mattpocock-skills:code-review` skill/);
    assert.ok(!prompt.includes("/code-review"));
    assert.match(prompt, /<issue>\n# Fix streak\n\nBody\n<\/issue>/);
    assert.match(prompt, /<coding-standards>\nPrefer value types\.\n<\/coding-standards>/);
    assert.match(prompt, /`git diff abc123\.\.\.HEAD`/);
  });

  test("inlines the standards of every platform the branch changes", () => {
    const sut = makeSUT(["# iOS Coding Standards", "# Android Coding Standards"]);

    const prompt = sut.prompt();

    assert.match(prompt, /<coding-standards>\n# iOS Coding Standards\n\n# Android Coding Standards\n<\/coding-standards>/);
  });

  test("says no standards apply when the branch changes neither platform", () => {
    const sut = makeSUT([]);

    const prompt = sut.prompt();

    assert.match(prompt, /<coding-standards>\nNone apply: this branch changes neither `ios\/` nor `android\/`\.\n<\/coding-standards>/);
  });

  test("follows the code review with a Design review through the codebase-design skill", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.ok(prompt.indexOf("`mattpocock-skills:code-review` skill") < prompt.indexOf("`mattpocock-skills:codebase-design` skill"));
    assert.match(prompt, /Fix every Spec, Standards and Design finding/);
    assert.match(prompt, /a deepening that reaches beyond this diff, stays unfixed/);
  });

  test("the agent builds and tests in the Sandbox, and the loop's Test run decides", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /for `ios\/`, run `xcodebuild` on the iPhone 17 simulator; for `android\/`, run `\.\/gradlew --continue -Dorg\.gradle\.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug` from `android\/`/);
    assert.match(prompt, /The loop's Test run follows your run and decides/);
    assert.ok(!prompt.includes("container"));
  });

  test("asks for fixes committed in the issue's commit format", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /Commit every fix on this branch as `\[#7\] - Imperative summary`/);
  });

  test("a run with host feedback fixes only that, without another review", () => {
    const sut = makeSUT();

    const prompt = sut.prompt("error: boom");

    assert.ok(!prompt.includes("code-review"));
    assert.ok(!prompt.includes("codebase-design"));
    assert.match(prompt, /Fix only what <host-feedback> reports/);
  });

  test("a first run carries no host feedback", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.ok(!prompt.includes("<host-feedback>"));
  });

  test("host feedback precedes the instructions and its fixes are part of done", () => {
    const sut = makeSUT();

    const prompt = sut.prompt("error: boom");

    assert.ok(prompt.indexOf("<host-feedback>\nerror: boom\n</host-feedback>") < prompt.indexOf("How to work:"));
    assert.match(prompt, /Done means[^\n]*every failure in <host-feedback> is fixed/);
  });
  test("a review asks for the list of findings left unfixed", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /List every finding you left unfixed[^\n]*`<unfixed-findings>`/);
  });

  test("a review asks for the count of findings the maintainer must decide", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /open when the maintainer must decide it[^\n]*the <issue> itself settles[^\n]*a later issue[^\n]*not open/);
    assert.match(prompt, /End your reply with `<open-findings>N<\/open-findings>`, N being the number of open findings/);
  });
});

describe("reviewerPrompt, PR body", () => {
  test("a review asks for a PR body drafted with the pr skill", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /`mattpocock-skills:pr` skill[^\n]*`<pr-body>`/);
  });

  test("the draft starts at the Summary, cites the Sandbox's own output and leaves the Closes line to the Host", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /starts at `## Summary`[^\n]*only output of commands you ran in this Sandbox[^\n]*`Refs #n`[^\n]*The Host puts `Closes #7\.` above it/);
  });

  test("a review is done only once the PR body is drafted", () => {
    const sut = makeSUT();

    const prompt = sut.prompt();

    assert.match(prompt, /Done means[^\n]*every finding is fixed or answered, the PR body is drafted/);
  });

  test("a run with host feedback drafts no PR body", () => {
    const sut = makeSUT();

    const prompt = sut.prompt("error: boom");

    assert.ok(!prompt.includes("pr-body"));
  });
});

describe("pullRequestDraft", () => {
  test("a reply with a draft gives the draft", () => {
    const sut = makeSUT();

    const body = sut.pullRequestDraft("Done.\n<pr-body>\n## Summary\n\nShows the Streak badge.\n</pr-body>\n<open-findings>0</open-findings>");

    assert.equal(body, "## Summary\n\nShows the Streak badge.");
  });

  test("a reply with no draft gives none", () => {
    const sut = makeSUT();

    const body = sut.pullRequestDraft("All fixed.\n<open-findings>0</open-findings>");

    assert.equal(body, undefined);
  });

  test("the last draft in the reply is the one given", () => {
    const sut = makeSUT();

    const body = sut.pullRequestDraft("I put it in `<pr-body>…</pr-body>`.\n<pr-body>## Summary</pr-body>");

    assert.equal(body, "## Summary");
  });
});

describe("pullRequestDraft, stray tags", () => {
  test("an unclosed mention before the draft stays out of it", () => {
    const sut = makeSUT();

    const body = sut.pullRequestDraft("The draft goes after `<pr-body>`.\n<pr-body>## Summary</pr-body>");

    assert.equal(body, "## Summary");
  });
});

describe("unfixedFindings", () => {
  test("a reply listing findings gives the list", () => {
    const sut = makeSUT();

    const unfixed = sut.unfixedFindings("Done.\n<unfixed-findings>\n- Stock theme: belongs to #231.\n</unfixed-findings>\n<open-findings>0</open-findings>");

    assert.equal(unfixed, "- Stock theme: belongs to #231.");
  });

  test("a reply with no list gives none", () => {
    const sut = makeSUT();

    const unfixed = sut.unfixedFindings("All fixed.\n<open-findings>0</open-findings>");

    assert.equal(unfixed, undefined);
  });

  test("an empty list gives none", () => {
    const sut = makeSUT();

    const unfixed = sut.unfixedFindings("<unfixed-findings>\n</unfixed-findings>");

    assert.equal(unfixed, undefined);
  });

  test("the last list in the reply is the one given", () => {
    const sut = makeSUT();

    const unfixed = sut.unfixedFindings("I list them in `<unfixed-findings>…</unfixed-findings>`.\n<unfixed-findings>- One.</unfixed-findings>");

    assert.equal(unfixed, "- One.");
  });
});

describe("hasOpenFindings", () => {
  test("a reply counting zero has none", () => {
    const sut = makeSUT();

    const open = sut.hasOpenFindings("All fixed.\n<open-findings>0</open-findings>\n<promise>COMPLETE</promise>");

    assert.equal(open, false);
  });

  test("a reply counting some has open findings", () => {
    const sut = makeSUT();

    const open = sut.hasOpenFindings("Declined one.\n<open-findings>1</open-findings>");

    assert.equal(open, true);
  });

  test("a reply giving no count has open findings", () => {
    const sut = makeSUT();

    const open = sut.hasOpenFindings("Done.");

    assert.equal(open, true);
  });

  test("the last count in the reply decides", () => {
    const sut = makeSUT();

    const open = sut.hasOpenFindings("I end with `<open-findings>0</open-findings>` when clean.\n<open-findings>2</open-findings>");

    assert.equal(open, true);
  });
});

// MARK: - Helpers

function makeSUT(standards = ["Prefer value types."]) {
  const issue: Issue = { number: 7, title: "Fix streak", body: "Body", labels: [], openBlockers: 0 };
  return {
    hasOpenFindings,
    unfixedFindings,
    pullRequestDraft,
    prompt: (feedback?: string) =>
      reviewerPrompt({ issue, branch: "issue/7-fix-streak", base: "abc123", standards, feedback }),
  };
}
