import { appendFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

export const required = (name: string): string => {
  const value = process.env[name];
  if (!value) throw new Error(`${name} is not set`);
  return value;
};

export const outputDir = (): string => required("OUTPUT_DIR");

export const writeText = (filename: string, value: string): void => {
  mkdirSync(outputDir(), { recursive: true });
  writeFileSync(join(outputDir(), filename), value);
};

export const readText = (filename: string): string => readFileSync(join(outputDir(), filename), "utf8");

export const failureReasonFile = "failure_reason.txt";

export const fail = (reason: string): never => {
  console.error(`FAILED: ${reason}`);
  writeText(failureReasonFile, reason);
  process.exit(1);
};

export const setOutputs = (outputs: Record<string, string>): void =>
  appendFileSync(required("GITHUB_OUTPUT"), Object.entries(outputs).map(([key, value]) => `${key}=${value}\n`).join(""));
