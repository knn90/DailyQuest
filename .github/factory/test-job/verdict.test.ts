import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { failedJobs, whyFailed } from "./verdict.js";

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

describe("whyFailed", () => {
  const job = (name: string, conclusion: string, runner_id: number | null) => ({ name, conclusion, runner_id });

  test("tells a job that never got a runner from one that failed or ran out of time", () => {
    const jobs = [job("iOS", "cancelled", 0), job("Android", "failure", 7), job("Factory scripts", "cancelled", 9)];

    assert.deepEqual(whyFailed(["ios", "android", "factory"], jobs), [
      "ios: no Mac runner acquired",
      "android: tests failed",
      "factory: timed out or cancelled",
    ]);
  });

  test("says a needed platform never ran when its job was skipped", () => {
    assert.deepEqual(whyFailed(["ios"], [job("iOS", "skipped", 0)]), ["ios: did not run"]);
    assert.deepEqual(whyFailed(["changes"], [job("Choose platforms", "failure", 3)]), ["changes: tests failed"]);
  });
});

