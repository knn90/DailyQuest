export const readyForAgent = "ready-for-agent";
export const readyForHuman = "ready-for-human";
export const attemptBudget = 3;
export const dirtyFeedback = "Your last run left uncommitted changes. Commit all changes: the host only tests a clean HEAD.";
export const unchangedHeadFeedback = "Your last run made no new commits, so these failures still stand:";
const maxFencedChars = 60_000;

export function isGuarded(path: string): boolean {
  const segments = path.split("/");
  const file = segments.at(-1) ?? "";
  return (
    segments[0] === ".sandcastle" ||
    segments[0] === ".github" ||
    /^Package(@swift-[\d.]+)?\.(swift|resolved)$/.test(file) ||
    [".pbxproj", ".xcconfig", ".sh"].some((extension) => file.endsWith(extension)) ||
    segments.slice(0, -1).some((dir) => dir === ".swiftpm" || dir === "scripts" || dir.endsWith(".xcodeproj") || dir.endsWith(".xcworkspace"))
  );
}

export function fenced(text: string): string {
  const bounded = text.length > maxFencedChars ? `${text.slice(0, maxFencedChars)}\n… truncated` : text;
  const longestBacktickRun = Math.max(2, ...(bounded.match(/`+/g) ?? []).map((run) => run.length));
  const fence = "`".repeat(longestBacktickRun + 1);
  return `${fence}text\n${bounded}\n${fence}`;
}

export const loopMarker = "<!-- afk-loop -->";
export const revisionSummaryMarker = "<!-- afk-loop:revision-summary -->";

export const diffGuardWhy = "the branch touches files the Diff guard protects, so the host won't test it";
export const budgetSpentWhy = `the Attempt budget (${attemptBudget}) ran out without a green Host test run`;

export function guardedFilesDetails(files: readonly string[]): string {
  return `Guarded files:\n\n${fenced(files.join("\n"))}`;
}

export function lastAttemptDetails(log: string, rawLog?: string): string {
  const rawLogNote = rawLog ? ` (Host test run output filtered; raw log on the host: \`${rawLog}\`)` : "";
  return `Feedback from the last Attempt${rawLogNote}:\n\n${fenced(log)}`;
}
