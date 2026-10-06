import Testing
import Foundation
import Core
@testable import Onboarding

@Suite("StarterChecklistItem")
struct StarterChecklistItemTests {
    @Test("the catalog offers ten curated starters")
    func catalogHasTenCuratedStarters() {
        let sut = makeSUT()

        #expect(sut.count == 10)
    }

    @Test("the catalog titles match the ticket, in order")
    func catalogTitlesMatchTheTicket() {
        let sut = makeSUT()

        let titles = sut.map(\.title)

        #expect(titles == [
            "Read",
            "Walk 10 min",
            "Meditate 2 min",
            "Journal 1 line",
            "Push-ups",
            "Drink water",
            "Stretch",
            "Language practice",
            "Tidy 5 min",
            "Gratitude",
        ])
    }

    @Test("every catalog starter has a non-blank title")
    func everyStarterHasATitle() {
        let sut = makeSUT()

        for starter in sut {
            #expect(!starter.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    @Test("every catalog starter has a cue time with a valid hour and minute")
    func everyStarterHasAValidCueTime() throws {
        let sut = makeSUT()

        for starter in sut {
            let hour = try #require(starter.cueTime.hour)
            let minute = try #require(starter.cueTime.minute)
            #expect((0...23).contains(hour))
            #expect((0...59).contains(minute))
        }
    }

    @Test("catalog starter ids are non-empty and unique")
    func starterIdsAreNonEmptyAndUnique() {
        let sut = makeSUT()

        let ids = sut.map(\.id)

        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { !$0.isEmpty })
    }

    // MARK: - Helpers

    private func makeSUT() -> [StarterChecklistItem] {
        StarterChecklistItem.catalog
    }
}
