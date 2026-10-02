import type { CommentLine, ReviewComment } from "./afk-loop.js";
import { loopMarker, revisionSummaryMarker } from "./loop-rules.js";

export interface AuthoredComment {
  readonly author: { readonly login: string } | null;
  readonly authorAssociation: string;
  readonly body: string;
  readonly at?: string;
}

export interface PullRequestFeedback {
  readonly threads: readonly {
    readonly id: string;
    readonly isResolved: boolean;
    readonly path: string;
    readonly line: number | null;
    readonly diffHunk: string;
    readonly comments: readonly AuthoredComment[];
  }[];
  readonly comments: readonly AuthoredComment[];
  readonly reviews: readonly AuthoredComment[];
}

const writeAccess = ["OWNER", "MEMBER", "COLLABORATOR"];
const loopAuthor = "AFK loop";

function isLoops(comment: AuthoredComment): boolean {
  return comment.body.startsWith(loopMarker) || comment.body.startsWith(revisionSummaryMarker);
}

function line(comment: AuthoredComment): CommentLine {
  return isLoops(comment)
    ? { author: loopAuthor, body: comment.body.slice(loopMarker.length).trim() }
    : { author: comment.author?.login ?? "ghost", body: comment.body };
}

export function revisionNumber(commentBodies: readonly string[]): number {
  return commentBodies.filter((body) => body.startsWith(loopMarker) || body.startsWith(revisionSummaryMarker)).length + 1;
}

export function openFeedback({ threads, comments, reviews }: PullRequestFeedback): ReviewComment[] {
  const heard = (comment: AuthoredComment) => writeAccess.includes(comment.authorAssociation);
  const inline = threads
    .filter((thread) => !thread.isResolved)
    .flatMap((thread): ReviewComment[] => {
      const [first, ...replies] = thread.comments.filter(heard).map(line);
      if (!first || first.author === loopAuthor) return [];
      return [{ thread: thread.id, ...first, path: thread.path, ...(thread.line ? { line: thread.line } : {}), diffHunk: thread.diffHunk, replies }];
    });

  const lastSummary = comments.findLast((comment) => comment.body.startsWith(revisionSummaryMarker))?.at ?? "";
  const unthreaded = [...comments, ...reviews]
    .filter((comment) => heard(comment) && !isLoops(comment) && comment.body.trim() !== "" && (comment.at ?? "") > lastSummary)
    .sort((a, b) => (a.at ?? "").localeCompare(b.at ?? ""))
    .map((comment): ReviewComment => ({ ...line(comment), replies: [] }));

  return [...inline, ...unthreaded];
}
