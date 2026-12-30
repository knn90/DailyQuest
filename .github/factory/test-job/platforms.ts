export type Platform = "ios" | "android" | "factory";

export const allPlatforms: Platform[] = ["ios", "android", "factory"];

const isTestJob = (file: string) =>
  file === ".github/workflows/test.yml" || (file.startsWith(".github/factory/test-job/") && !file.endsWith(".ts"));

const isAppCode = (folder: string) => (file: string) => file.startsWith(folder) && !file.endsWith(".md");

const needs: Record<Platform, (file: string) => boolean> = {
  ios: isAppCode("ios/"),
  android: isAppCode("android/"),
  factory: (file) => file.startsWith(".github/"),
};

export const platformsFor = (files: readonly string[]): Platform[] =>
  files.some(isTestJob) ? allPlatforms : allPlatforms.filter((platform) => files.some(needs[platform]));
