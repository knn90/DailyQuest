export type Platform = "ios" | "android";

interface PlatformRules {
  readonly root: string;
  readonly standards: string;
  readonly verified: string;
}

export const platformRules: Record<Platform, PlatformRules> = {
  ios: {
    root: "ios/",
    standards: "docs/agents/coding-standards-ios.md",
    verified: "every iOS package's tests and the app build on the iPhone 17 simulator",
  },
  android: {
    root: "android/",
    standards: "docs/agents/coding-standards-android.md",
    verified: "the Android unit tests, debug build and Lint",
  },
};

export const allPlatforms = Object.keys(platformRules) as Platform[];

export function platformsTouched(changedPaths: readonly string[]): Platform[] {
  return allPlatforms.filter((platform) => changedPaths.some((path) => path.startsWith(platformRules[platform].root)));
}

export function verifiedLine(platforms: readonly Platform[]): string {
  if (platforms.length === 0) return "No Test run: the branch changes neither `ios/` nor `android/`.";
  return `Verified: the Test run passed on the reviewed commit (${platforms.map((platform) => platformRules[platform].verified).join("; ")}).`;
}
