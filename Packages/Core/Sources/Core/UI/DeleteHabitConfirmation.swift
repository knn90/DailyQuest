/// Copy for the delete-habit confirmation, shared by the two places it can be triggered from:
/// the Today row's context menu and the habit sheet. Each site keeps its own
/// `.confirmationDialog`; only the wording lives here.
public enum DeleteHabitConfirmation {
    public static let title = "Delete this habit?"
    public static let message = "This permanently removes the habit and its history. This can't be undone."
}
