import { createHash } from "node:crypto";
import { existsSync, lstatSync, readdirSync, readFileSync, readlinkSync, type Stats } from "node:fs";
import { repoRoot } from "./host.js";

const gitDir = `${repoRoot}.git/`;

export function gitControlFingerprint(worktreePath: string): string {
  const worktreeAdmin = existsSync(`${gitDir}worktrees`) ? readdirSync(`${gitDir}worktrees`) : [];
  const paths = [
    `${gitDir}config`,
    `${gitDir}config.worktree`,
    `${worktreePath}/.git`,
    ...filesUnder(`${gitDir}hooks`),
    ...worktreeAdmin.flatMap((name) => ["commondir", "gitdir", "config.worktree"].map((file) => `${gitDir}worktrees/${name}/${file}`)),
  ];
  const hash = createHash("sha256");
  for (const path of paths) hash.update(`${path}\0${fingerprint(path)}\0`);
  return hash.digest("hex");
}

function filesUnder(dir: string): string[] {
  if (!existsSync(dir)) return [];
  return readdirSync(dir, { recursive: true, encoding: "utf8" }).map((entry) => `${dir}/${entry}`);
}

function fingerprint(path: string): string {
  const stat = lstatOrUndefined(path);
  if (!stat) return "absent";
  if (stat.isSymbolicLink()) return `symlink ${readlinkSync(path)}`;
  if (stat.isDirectory()) return "dir";
  return `${stat.mode} ${readFileSync(path, "base64")}`;
}

function lstatOrUndefined(path: string): Stats | undefined {
  try {
    return lstatSync(path);
  } catch {
    return undefined;
  }
}
