import { required, writeText } from "../shared/run.js";
import { issueText } from "./issue-context.js";

writeText("issue.md", issueText(required("ISSUE_NUMBER")));
