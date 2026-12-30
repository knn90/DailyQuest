import { allPlatforms } from "./platforms.js";

export type Needs = Record<string, { readonly result: string; readonly outputs?: Record<string, string> }>;

export const failedJobs = (needs: Needs): string[] => {
  const changes = needs.changes;
  if (changes?.result !== "success") return ["changes"];
  return allPlatforms.filter((platform) => changes.outputs?.[platform] === "true" && needs[platform]?.result !== "success");
};
