import { execFileSync } from "node:child_process";

export const statusMarker = "<!-- factory:status -->";

export const gh = (args: string[]): string =>
  execFileSync("gh", args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024, stdio: ["ignore", "pipe", "pipe"] });
