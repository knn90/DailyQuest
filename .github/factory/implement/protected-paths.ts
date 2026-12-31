const protectedNames = ["claude.md", "agents.md"];

export const isProtected = (file: string) => {
  const parts = file.toLowerCase().split("/");
  const dirs = parts.slice(0, -1);
  return (
    dirs[0] === ".github" ||
    dirs.includes(".claude") ||
    dirs.some((dir, i) => dir === "docs" && dirs[i + 1] === "agents") ||
    protectedNames.includes(parts.at(-1) ?? "")
  );
};
