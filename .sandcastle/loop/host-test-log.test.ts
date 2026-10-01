import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { failureSummary, failedStepsSummary } from "./host-test-log.js";

describe("failureSummary", () => {
  test("keeps compiler errors and failing tests, drops build noise", () => {
    const log = [
      "CompileSwift normal arm64 /w/Features/Today/Sources/Today/TodayView.swift",
      "/w/Features/Today/Sources/Today/TodayView.swift:12:5: error: cannot find 'streak' in scope",
      "/w/Features/Today/Sources/Today/TodayView.swift:20:1: warning: unused variable",
      "Test case 'TodayViewModelTests/showsProgress()' failed on 'iPhone 17' (0.002 seconds)",
      "✘ Test showsProgress() recorded an issue at TodayViewModelTests.swift:30:9: Expectation failed: (progress → 0.5) == 1",
      "Test case 'TodayViewModelTests/startsEmpty()' passed on 'iPhone 17' (0.001 seconds)",
      "Failing tests:",
      "\tTodayViewModelTests.showsProgress()",
      "",
      "** TEST FAILED **",
    ].join("\n");

    assert.deepEqual(failureSummary(log).split("\n"), [
      "/w/Features/Today/Sources/Today/TodayView.swift:12:5: error: cannot find 'streak' in scope",
      "Test case 'TodayViewModelTests/showsProgress()' failed on 'iPhone 17' (0.002 seconds)",
      "✘ Test showsProgress() recorded an issue at TodayViewModelTests.swift:30:9: Expectation failed: (progress → 0.5) == 1",
      "Failing tests:",
      "\tTodayViewModelTests.showsProgress()",
      "** TEST FAILED **",
    ]);
  });

  test("keeps the commands listed under a failed build", () => {
    const log = ["The following build commands failed:", "\tSwiftCompile normal arm64 /w/A.swift", "(1 failure)"].join("\n");

    assert.deepEqual(failureSummary(log).split("\n"), ["The following build commands failed:", "\tSwiftCompile normal arm64 /w/A.swift"]);
  });

  test("drops repeated lines", () => {
    const error = "/w/A.swift:1:1: error: boom";
    const log = [error, "noise", error].join("\n");

    assert.equal(failureSummary(log), error);
  });

  test("caps the summary at 200 lines", () => {
    const log = Array.from({ length: 300 }, (_, i) => `/w/A.swift:${i}:1: error: boom`).join("\n");

    assert.equal(failureSummary(log).split("\n").length, 200);
  });

  test("joins failing steps under their names, capped at 200 lines in total", () => {
    const steps = ["Core", "Today"].map((name) => ({
      name,
      output: Array.from({ length: 150 }, (_, i) => `/w/${name}.swift:${i}:1: error: boom`).join("\n"),
    }));

    const lines = failedStepsSummary(steps).split("\n");

    assert.equal(lines.length, 200);
    assert.deepEqual([lines[0], lines[151]], ["## Core", "## Today"]);
  });

  test("falls back to the log's tail when no failure line matches", () => {
    const log = Array.from({ length: 80 }, (_, i) => `line ${i}`).join("\n");

    assert.deepEqual(failureSummary(log).split("\n"), Array.from({ length: 50 }, (_, i) => `line ${i + 30}`));
  });
});
