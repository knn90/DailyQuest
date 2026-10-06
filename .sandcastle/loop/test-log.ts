const maxLines = 200;
const tailLines = 50;

export interface FailureFormat {
  readonly line: RegExp;
  readonly blockHeader: RegExp;
  readonly blockLine: RegExp;
}

export const xcodeFailures: FailureFormat = {
  line: /\berror:|✘|\bfailed\b|\bFAILED\b/,
  blockHeader: /^(Failing tests|The following build commands failed):/,
  blockLine: /^\s+\S/,
};

export const gradleFailures: FailureFormat = {
  line: /^e: |\bFAILED\b|\bfailed\b|: Error: |^\s+\S*(Error|Exception)\b/,
  blockHeader: /^\* What went wrong:/,
  blockLine: /\S/,
};

export interface StepOutput {
  readonly name: string;
  readonly output: string;
  readonly failures: FailureFormat;
}

export function failureSummary(output: string, format: FailureFormat, lineLimit = maxLines): string {
  const all = output.split("\n");
  const kept = new Set<string>();
  let inFailureBlock = false;
  for (const line of all) {
    inFailureBlock = format.blockHeader.test(line) || (inFailureBlock && format.blockLine.test(line));
    if (inFailureBlock || format.line.test(line)) kept.add(line);
  }
  const summary = kept.size > 0 ? [...kept] : all.filter(Boolean).slice(-tailLines);
  return summary.slice(0, lineLimit).join("\n");
}

export function failedStepsSummary(steps: readonly StepOutput[]): string {
  const share = Math.floor(maxLines / steps.length) - 1;
  return steps.map((step) => `## ${step.name}\n${failureSummary(step.output, step.failures, share)}`).join("\n");
}
