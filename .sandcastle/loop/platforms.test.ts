import assert from "node:assert/strict";
import { describe, test } from "node:test";
import { platformsTouched, verifiedLine } from "./platforms.js";

describe("platformsTouched", () => {
  test("a path under ios/ routes to iOS", () => {
    const sut = makeSUT();

    const platforms = sut.platformsTouched(["ios/Features/Today/Sources/Today/TodayView.swift", "README.md"]);

    assert.deepEqual(platforms, ["ios"]);
  });

  test("a path under android/ routes to Android", () => {
    const sut = makeSUT();

    const platforms = sut.platformsTouched(["android/app/build.gradle.kts"]);

    assert.deepEqual(platforms, ["android"]);
  });

  test("paths under both route to both, iOS first", () => {
    const sut = makeSUT();

    const platforms = sut.platformsTouched(["android/core/Streak.kt", "ios/Packages/Core/Streak.swift"]);

    assert.deepEqual(platforms, ["ios", "android"]);
  });

  test("docs and loop tooling route to neither", () => {
    const sut = makeSUT();

    const platforms = sut.platformsTouched(["docs/agents/coding-standards-android.md", ".sandcastle/afk.ts", "iosevka.txt", "PRODUCT.md"]);

    assert.deepEqual(platforms, []);
  });
});

describe("verifiedLine", () => {
  test("names what each touched platform's Test run covered", () => {
    const sut = makeSUT();

    const line = sut.verifiedLine(["ios", "android"]);

    assert.match(line, /^Verified: the Test run passed on the reviewed commit \(.*iPhone 17 simulator; .*Android unit tests, debug build and Lint\)\.$/);
  });

  test("says there was no Test run when neither platform is touched", () => {
    const sut = makeSUT();

    const line = sut.verifiedLine([]);

    assert.match(line, /^No Test run/);
  });
});

// MARK: - Helpers

function makeSUT() {
  return { platformsTouched, verifiedLine };
}
