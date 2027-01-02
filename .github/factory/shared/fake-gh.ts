import { execFileSync } from "node:child_process";
import { chmodSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export interface Reply {
  readonly args: readonly string[];
  readonly stdout: string;
  readonly stderr?: string;
  readonly status?: number;
}

export const notFound = (args: readonly string[]): Reply => ({ args, stdout: '{"message":"Not Found"}', stderr: "gh: Not Found (HTTP 404)", status: 1 });

const fakeGhSource = `#!/usr/bin/env node
const fs = require("node:fs");
const path = require("node:path");
const dir = __dirname;
const args = process.argv.slice(2);
fs.appendFileSync(path.join(dir, "calls.jsonl"), JSON.stringify(args) + "\\n");
const replies = JSON.parse(fs.readFileSync(path.join(dir, "replies.json"), "utf8"));
const reply = replies.find((r) => r.args.every((arg, i) => args[i] === arg));
process.stdout.write(reply ? reply.stdout : "");
process.stderr.write(reply?.stderr ?? "");
process.exitCode = reply?.status ?? 0;
`;

export const fakeGh = (replies: readonly Reply[] = []) => {
  const dir = mkdtempSync(join(tmpdir(), "fake-gh-"));
  writeFileSync(join(dir, "replies.json"), JSON.stringify(replies));
  writeFileSync(join(dir, "calls.jsonl"), "");
  writeFileSync(join(dir, "gh"), fakeGhSource);
  chmodSync(join(dir, "gh"), 0o755);

  const calls = (): string[][] =>
    readFileSync(join(dir, "calls.jsonl"), "utf8").split("\n").filter(Boolean).map((line) => JSON.parse(line));

  const run = (script: URL, env: Record<string, string> = {}): string =>
    execFileSync(process.execPath, ["--import", "tsx", fileURLToPath(script)], {
      encoding: "utf8",
      env: { ...process.env, ...env, PATH: `${dir}:${process.env.PATH}` },
    });

  const writeFile = (name: string, content: unknown): string => {
    const file = join(dir, name);
    writeFileSync(file, JSON.stringify(content));
    return file;
  };

  return { calls, run, writeFile, path: `${dir}:${process.env.PATH}` };
};
