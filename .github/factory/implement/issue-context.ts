import { statusMarker } from "../shared/gh.js";

interface Comment {
  readonly author?: { readonly login?: string } | null;
  readonly body?: string;
}

export interface IssueJson {
  readonly title?: string;
  readonly body?: string;
  readonly author?: { readonly login?: string } | null;
  readonly comments?: readonly Comment[];
}

export interface IssueSnapshot {
  readonly title: string;
  readonly text: string;
}

const afkLoopOpenings = ["<!-- afk-loop -->", "Handed off to a human:"];

const withoutHtmlComments = (text: string) => text.replace(/<!--[\s\S]*?(?:-->|$)/g, "").trim();

const fromLoop = (body: string) => afkLoopOpenings.some((opening) => body.startsWith(opening)) || body.includes(statusMarker);

export const composeIssue = (issue: IssueJson, canWrite: (login: string) => boolean): IssueSnapshot => {
  const title = withoutHtmlComments(issue.title ?? "");
  const comments = (issue.comments ?? [])
    .filter((comment) => canWrite(comment.author?.login ?? "") && !fromLoop(comment.body ?? ""))
    .map((comment) => `## Comment\n\n${withoutHtmlComments(comment.body ?? "")}`);
  const text = [`# ${title}`, withoutHtmlComments(issue.body ?? ""), ...comments].join("\n\n");
  return { title, text };
};

export const fence = (text: string, tag: string) => `<${tag}>\n${text.replaceAll(tag, "")}\n</${tag}>`;
