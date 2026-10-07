import type { SandboxExec, TestRunner } from "./afk-loop.js";

export type Platform = "ios" | "android";

export const iosSimulator = "iPhone 17";

interface PlatformRules {
  readonly root: string;
  readonly standards: string;
  readonly verified: string;
}

export const platformRules: Record<Platform, PlatformRules> = {
  ios: {
    root: "ios",
    standards: "docs/agents/coding-standards-ios.md",
    verified: `every iOS package's tests and the app build on the ${iosSimulator} simulator`,
  },
  android: {
    root: "android",
    standards: "docs/agents/coding-standards-android.md",
    verified: "the Android unit tests, debug build and Lint",
  },
};

export const allPlatforms = Object.keys(platformRules) as Platform[];

export function folder(platform: Platform): string {
  return `${platformRules[platform].root}/`;
}

export const changesNoPlatform = `changes neither ${allPlatforms.map((platform) => `\`${folder(platform)}\``).join(" nor ")}`;

export function platformsChanged(changedPaths: readonly string[]): Platform[] {
  return allPlatforms.filter((platform) => changedPaths.some((path) => path.startsWith(folder(platform))));
}

export async function testChangedPlatforms(testRunner: TestRunner, sandbox: SandboxExec, branch: string, platforms: readonly Platform[]) {
  return platforms.length > 0 ? testRunner.run(sandbox, branch, platforms) : { passed: true, log: "" };
}

export function verifiedLine(platforms: readonly Platform[]): string {
  if (platforms.length === 0) return `No Test run: the branch ${changesNoPlatform}.`;
  return `Verified: the Test run passed on the reviewed commit (${platforms.map((platform) => platformRules[platform].verified).join("; ")}).`;
}
