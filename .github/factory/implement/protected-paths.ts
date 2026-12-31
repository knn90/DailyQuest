const protectedDirs = [".github/", ".claude/", "docs/agents/"];
const protectedNames = ["CLAUDE.md", "AGENTS.md"];

export const isProtected = (file: string) =>
  protectedDirs.some((dir) => file.startsWith(dir)) || protectedNames.includes(file.split("/").at(-1) ?? "");
