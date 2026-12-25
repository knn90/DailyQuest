public enum ScheduleChip: CaseIterable, Sendable {
    case daily
    case weekly

    var title: String {
        switch self {
        case .daily: ChecklistItemCopy.dailyChip
        case .weekly: ChecklistItemCopy.weeklyChip
        }
    }
}
