import Foundation

/// A curated, ready-to-seed starter task shown during onboarding. Unlike `Core.ChecklistItem`, the cue time is
/// always present, so `cueTime` is non-optional here.
public struct StarterChecklistItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let cueTime: DateComponents

    public init(
        id: String,
        title: String,
        cueTime: DateComponents
    ) {
        self.id = id
        self.title = title
        self.cueTime = cueTime
    }
}

public extension StarterChecklistItem {
    /// The fixed set of starters offered on the onboarding pick screen.
    static let catalog: [StarterChecklistItem] = [
        StarterChecklistItem(
            id: "read",
            title: "Read",
            cueTime: at(21, 00)
        ),
        StarterChecklistItem(
            id: "walk",
            title: "Walk 10 min",
            cueTime: at(7, 30)
        ),
        StarterChecklistItem(
            id: "meditate",
            title: "Meditate 2 min",
            cueTime: at(7, 00)
        ),
        StarterChecklistItem(
            id: "journal",
            title: "Journal 1 line",
            cueTime: at(21, 30)
        ),
        StarterChecklistItem(
            id: "pushups",
            title: "Push-ups",
            cueTime: at(8, 00)
        ),
        StarterChecklistItem(
            id: "water",
            title: "Drink water",
            cueTime: at(9, 00)
        ),
        StarterChecklistItem(
            id: "stretch",
            title: "Stretch",
            cueTime: at(18, 00)
        ),
        StarterChecklistItem(
            id: "language",
            title: "Language practice",
            cueTime: at(12, 30)
        ),
        StarterChecklistItem(
            id: "tidy",
            title: "Tidy 5 min",
            cueTime: at(19, 00)
        ),
        StarterChecklistItem(
            id: "gratitude",
            title: "Gratitude",
            cueTime: at(22, 00)
        ),
    ]

    private static func at(_ hour: Int, _ minute: Int) -> DateComponents {
        DateComponents(hour: hour, minute: minute)
    }
}
