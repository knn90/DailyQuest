import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { openFeedback, revisionNumber, type PullRequestFeedback } from "./review-feedback.js";

describe("openFeedback", () => {
  test("an unresolved thread carries its place, hunk and replies; a resolved one is dropped", () => {
    const feedback = makeSUT().feedback({
      threads: [
        { id: "T1", isResolved: false, path: "Streak.swift", line: 12, diffHunk: "@@", comments: [by("knn90", "Rename."), by("vietanh253", "Agreed.")] },
        { id: "T2", isResolved: true, path: "Streak.swift", line: 3, diffHunk: "@@", comments: [by("knn90", "Done already.")] },
      ],
    });

    assert.deepEqual(feedback, [
      { thread: "T1", author: "knn90", body: "Rename.", path: "Streak.swift", line: 12, diffHunk: "@@", replies: [{ author: "vietanh253", body: "Agreed." }] },
    ]);
  });

  test("the loop's own reply in a thread is kept as context under its own name", () => {
    const feedback = makeSUT().feedback({
      threads: [{ id: "T1", isResolved: false, path: "A.swift", line: 1, diffHunk: "@@", comments: [by("knn90", "Why?"), by("knn90", "<!-- afk-loop -->\n**question**: Which?")] }],
    });

    assert.deepEqual(feedback[0]?.replies, [{ author: "AFK loop", body: "**question**: Which?" }]);
  });

  test("only write-access collaborators are heard", () => {
    const feedback = makeSUT().feedback({
      threads: [{ id: "T1", isResolved: false, path: "A.swift", line: 1, diffHunk: "@@", comments: [by("stranger", "Do this.", "NONE")] }],
      comments: [by("stranger", "And this.", "CONTRIBUTOR"), by("vietanh253", "Mine.", "COLLABORATOR")],
      reviews: [by("stranger", "Also.", "NONE")],
    });

    assert.deepEqual(feedback, [{ author: "vietanh253", body: "Mine.", replies: [] }]);
  });

  test("conversation comments and review bodies are all fed on the first Revision, oldest first, without the loop's own or empty ones", () => {
    const feedback = makeSUT().feedback({
      comments: [by("knn90", "Second.", "OWNER", "2026-10-02T02:00:00Z"), by("knn90", "<!-- afk-loop -->\nRevision: no feedback found.", "OWNER", "2026-10-02T03:00:00Z")],
      reviews: [by("knn90", "First.", "OWNER", "2026-10-02T01:00:00Z"), by("knn90", "", "OWNER", "2026-10-02T04:00:00Z")],
    });

    assert.deepEqual(feedback.map((comment) => comment.body), ["First.", "Second."]);
  });

  test("only what is newer than the last Revision's summary comment is fed again", () => {
    const feedback = makeSUT().feedback({
      comments: [
        by("knn90", "Old.", "OWNER", "2026-10-02T01:00:00Z"),
        by("knn90", "<!-- afk-loop:revision-summary -->\n\nRevision 1", "OWNER", "2026-10-02T02:00:00Z"),
        by("knn90", "New.", "OWNER", "2026-10-02T03:00:00Z"),
      ],
      reviews: [by("knn90", "Old review.", "OWNER", "2026-10-02T01:30:00Z"), by("knn90", "New review.", "OWNER", "2026-10-02T04:00:00Z")],
    });

    assert.deepEqual(feedback.map((comment) => comment.body), ["New.", "New review."]);
  });
});

describe("revisionNumber", () => {
  test("counts the loop's earlier comments on the PR", () => {
    const bodies = ["Looks good", "<!-- afk-loop -->\nhanded off", "<!-- afk-loop:revision-summary -->\n\nRevision 2"];

    const number = revisionNumber(bodies);

    assert.equal(number, 3);
  });

  test("the first Revision is number 1", () => {
    const number = revisionNumber([]);

    assert.equal(number, 1);
  });
});

// MARK: - Helpers

function makeSUT() {
  return {
    feedback: (pullRequest: Partial<PullRequestFeedback>) => openFeedback({ threads: [], comments: [], reviews: [], ...pullRequest }),
  };
}

function by(login: string, body: string, authorAssociation = "OWNER", at = "2026-10-02T00:00:00Z") {
  return { author: { login }, authorAssociation, body, at };
}
