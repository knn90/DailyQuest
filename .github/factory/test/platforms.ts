export type Platform = "ios" | "android" | "factory";

export const allPlatforms: Platform[] = ["ios", "android", "factory"];

const isTestJob = (file: string) =>
  file === ".github/workflows/test.yml" || (file.startsWith(".github/factory/test/") && file.endsWith(".sh"));

const needs = (files: readonly string[], platform: Platform) =>
  platform === "factory"
    ? files.some((file) => file.startsWith(".github/"))
    : files.some((file) => file.startsWith(`${platform}/`) && !file.endsWith(".md"));

export const platformsFor = (files: readonly string[]): Platform[] =>
  files.some(isTestJob) ? allPlatforms : allPlatforms.filter((platform) => needs(files, platform));
