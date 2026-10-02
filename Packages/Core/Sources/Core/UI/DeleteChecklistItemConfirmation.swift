/// Copy for the delete-task confirmation, shared by the two places it can be triggered from:
/// the Today row's context menu and the task sheet. Each site keeps its own
/// `.confirmationDialog`; only the wording lives here.
public enum DeleteChecklistItemConfirmation {
    public static let title = "Delete this task?"
    public static let message = "This permanently removes the task and its history. This can't be undone."
}
