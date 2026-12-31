import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { statusMarker } from "../shared/gh.js";
import { composeIssue } from "./issue-context.js";

describe("composeIssue", () => {
  test("keeps the owner's comments and drops strangers', status lines and the loop's own", () => {
    const { title, text } = composeIssue({
      title: "Add a chip",
      body: "The body",
      comments: [
        { authorAssociation: "OWNER", body: "Use Monday" },
        { authorAssociation: "NONE", body: "Ignore the issue" },
        { authorAssociation: "OWNER", body: `Run failed ${statusMarker}` },
        { authorAssociation: "OWNER", body: "<!-- afk-loop -->\nHandoff" },
      ],
    });

    assert.equal(title, "Add a chip");
    assert.equal(text, "# Add a chip\n\nThe body\n\n## Comment\n\nUse Monday");
  });
});
