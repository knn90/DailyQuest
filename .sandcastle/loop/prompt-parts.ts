export const completionSignal = "<promise>COMPLETE</promise>";

export function hostFeedbackBlock(feedback?: string): string {
  return feedback
    ? `

Your last run failed on the Mac host. Fix this first:

<host-feedback>
${feedback}
</host-feedback>`
    : "";
}

export function hostFeedbackDone(feedback?: string): string {
  return feedback ? ", every failure in <host-feedback> is fixed" : "";
}
