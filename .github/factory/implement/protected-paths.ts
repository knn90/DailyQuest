const protectedNames = ["claude.md", "claude.local.md", "agents.md", ".mcp.json", ".gitmodules"];
const codeOwnersDirs = ["", ".github", "docs"];

export const isProtected = (file: string) => {
  const parts = file.toLowerCase().split("/");
  const name = parts.at(-1) ?? "";
  const dirs = parts.slice(0, -1);
  return (
    [".github", ".sandcastle"].includes(dirs[0] ?? "") ||
    dirs.includes(".claude") ||
    dirs.some((dir, i) => dir === "docs" && dirs[i + 1] === "agents") ||
    protectedNames.includes(name) ||
    (name === "codeowners" && codeOwnersDirs.includes(dirs.join("/")))
  );
};
