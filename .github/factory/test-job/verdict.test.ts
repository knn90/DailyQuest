import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { failedJobs } from "./verdict.js";

const chose = (ios: boolean, android: boolean, factory: boolean) => ({
  result: "success",
  outputs: { ios: String(ios), android: String(android), factory: String(factory) },
});

describe("failedJobs", () => {
  test("passes a docs-only PR whose platform jobs were all skipped", () => {
    assert.deepEqual(
      failedJobs({ changes: chose(false, false, false), ios: { result: "skipped" }, android: { result: "skipped" }, factory: { result: "skipped" } }),
      [],
    );
  });

  test("passes when every needed platform passed and the rest were skipped", () => {
    assert.deepEqual(
      failedJobs({ changes: chose(true, false, true), ios: { result: "success" }, android: { result: "skipped" }, factory: { result: "success" } }),
      [],
    );
  });

  test("fails each needed platform that failed, was cancelled or never ran", () => {
    assert.deepEqual(
      failedJobs({ changes: chose(true, true, true), ios: { result: "cancelled" }, android: { result: "failure" }, factory: { result: "skipped" } }),
      ["ios", "android", "factory"],
    );
  });

  test("fails when choosing platforms failed", () => {
    assert.deepEqual(
      failedJobs({ changes: { result: "failure", outputs: {} }, ios: { result: "skipped" }, android: { result: "skipped" }, factory: { result: "skipped" } }),
      ["changes"],
    );
  });
});
