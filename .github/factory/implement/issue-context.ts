import { gh, statusMarker } from "../shared/gh.js";

interface Comment {
  readonly authorAssociation?: string;
  readonly body?: string;
}

interface IssueJson {
  readonly title?: string;
  readonly body?: string;
  readonly comments?: readonly Comment[];
}

const writeAccess = ["OWNER", "COLLABORATOR"];
const afkLoopOpenings = ["<!-- afk-loop -->", "Handed off to a human:"];

const trusted = (comment: Comment) => {
  const body = comment.body ?? "";
  return (
    writeAccess.includes(comment.authorAssociation ?? "NONE") &&
    !afkLoopOpenings.some((opening) => body.startsWith(opening)) &&
    !body.includes(statusMarker)
  );
};

export const composeIssue = (issue: IssueJson) => {
  const title = issue.title ?? "";
  const comments = (issue.comments ?? []).filter(trusted);
  const text = [`# ${title}`, issue.body ?? "", ...comments.map((comment) => `## Comment\n\n${comment.body ?? ""}`)].join("\n\n");
  return { title, text };
};

export const issueText = (number: string) => composeIssue(JSON.parse(gh(["issue", "view", number, "--json", "title,body,comments"]))).text;
