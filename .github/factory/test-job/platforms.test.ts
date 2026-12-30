import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { platformsFor } from "./platforms.js";

describe("platformsFor", () => {
  test("tests nothing for docs alone", () => {
    assert.deepEqual(platformsFor(["README.md", "docs/agents/git-conventions.md", "GLOSSARY.md"]), []);
  });

  test("tests iOS for a change under ios/", () => {
    assert.deepEqual(platformsFor(["ios/Features/Today/Sources/Today/TodayView.swift"]), ["ios"]);
  });

  test("tests Android for a change under android/, and both when both change", () => {
    assert.deepEqual(platformsFor(["android/app/build.gradle.kts"]), ["android"]);
    assert.deepEqual(platformsFor(["android/core/src/main/A.kt", "ios/DailyQuest/App.swift"]), ["ios", "android"]);
  });

  test("tests the Factory's scripts for a change under .github/", () => {
    assert.deepEqual(platformsFor([".github/factory/shared/gh.ts"]), ["factory"]);
  });

  test("skips a platform whose only change is its docs", () => {
    assert.deepEqual(platformsFor(["ios/CLAUDE.md", "android/README.md"]), []);
  });

  test("tests everything when the test job itself changes", () => {
    assert.deepEqual(platformsFor([".github/workflows/test.yml"]), ["ios", "android", "factory"]);
    assert.deepEqual(platformsFor([".github/factory/test-job/ios.sh"]), ["ios", "android", "factory"]);
    assert.deepEqual(platformsFor([".github/factory/test-job/simulator.py"]), ["ios", "android", "factory"]);
    assert.deepEqual(platformsFor([".github/factory/test-job/platforms.ts"]), ["factory"]);
  });
});
