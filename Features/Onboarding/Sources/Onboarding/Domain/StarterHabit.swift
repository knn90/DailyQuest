import Foundation

/// A curated, ready-to-seed habit shown during onboarding. Unlike `Core.Habit`, every field is
/// pre-filled — the value the catalog adds is that identity, tiny version, and cue time are always
/// present, so `identityTag` / `tinyVersion` / `cueTime` are non-optional here.
public struct StarterHabit: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let identityTag: String
    public let tinyVersion: String
    public let cueTime: DateComponents

    public init(
        id: String,
        title: String,
        identityTag: String,
        tinyVersion: String,
        cueTime: DateComponents
    ) {
        self.id = id
        self.title = title
        self.identityTag = identityTag
        self.tinyVersion = tinyVersion
        self.cueTime = cueTime
    }
}

public extension StarterHabit {
    /// The fixed set of starters offered on the onboarding pick screen.
    static let catalog: [StarterHabit] = [
        StarterHabit(
            id: "read",
            title: "Read",
            identityTag: "Reader",
            tinyVersion: "Read one page",
            cueTime: at(21, 00)
        ),
        StarterHabit(
            id: "walk",
            title: "Walk 10 min",
            identityTag: "Active person",
            tinyVersion: "Put on your shoes and step outside",
            cueTime: at(7, 30)
        ),
        StarterHabit(
            id: "meditate",
            title: "Meditate 2 min",
            identityTag: "Calm, mindful person",
            tinyVersion: "Take three slow breaths",
            cueTime: at(7, 00)
        ),
        StarterHabit(
            id: "journal",
            title: "Journal 1 line",
            identityTag: "Reflective person",
            tinyVersion: "Write one sentence about today",
            cueTime: at(21, 30)
        ),
        StarterHabit(
            id: "pushups",
            title: "Push-ups",
            identityTag: "Strong person",
            tinyVersion: "Do a single push-up",
            cueTime: at(8, 00)
        ),
        StarterHabit(
            id: "water",
            title: "Drink water",
            identityTag: "Someone who stays hydrated",
            tinyVersion: "Drink one glass of water",
            cueTime: at(9, 00)
        ),
        StarterHabit(
            id: "stretch",
            title: "Stretch",
            identityTag: "Someone who cares for their body",
            tinyVersion: "Stretch for thirty seconds",
            cueTime: at(18, 00)
        ),
        StarterHabit(
            id: "language",
            title: "Language practice",
            identityTag: "Language learner",
            tinyVersion: "Learn one new word",
            cueTime: at(12, 30)
        ),
        StarterHabit(
            id: "tidy",
            title: "Tidy 5 min",
            identityTag: "Someone who keeps a tidy space",
            tinyVersion: "Tidy one surface",
            cueTime: at(19, 00)
        ),
        StarterHabit(
            id: "gratitude",
            title: "Gratitude",
            identityTag: "Grateful person",
            tinyVersion: "Name one good thing about today",
            cueTime: at(22, 00)
        ),
    ]

    private static func at(_ hour: Int, _ minute: Int) -> DateComponents {
        DateComponents(hour: hour, minute: minute)
    }
}
