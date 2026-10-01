const maxLines = 200;
const tailLines = 50;
const failureLine = /\berror:|✘|\bfailed\b|\bFAILED\b/;
const failureBlockHeader = /^(Failing tests|The following build commands failed):/;

export interface StepOutput {
  readonly name: string;
  readonly output: string;
}

export function failureSummary(output: string, lineLimit = maxLines): string {
  const all = output.split("\n");
  const kept = new Set<string>();
  let inFailureBlock = false;
  for (const line of all) {
    inFailureBlock = failureBlockHeader.test(line) || (inFailureBlock && /^\s+\S/.test(line));
    if (inFailureBlock || failureLine.test(line)) kept.add(line);
  }
  const summary = kept.size > 0 ? [...kept] : all.filter(Boolean).slice(-tailLines);
  return summary.slice(0, lineLimit).join("\n");
}

export function failedStepsSummary(steps: readonly StepOutput[]): string {
  const share = Math.floor(maxLines / steps.length) - 1;
  return steps.map((step) => `## ${step.name}\n${failureSummary(step.output, share)}`).join("\n");
}
