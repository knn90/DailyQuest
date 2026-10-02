import Testing
import Foundation
import Core
@testable import Onboarding

@Suite("StarterChecklistItemCatalog")
struct StarterChecklistItemCatalogTests {
    @Test func catalogHasTenCuratedStarters() {
        #expect(StarterChecklistItem.catalog.count == 10)
    }

    @Test func catalogTitlesMatchTheTicket() {
        let titles = StarterChecklistItem.catalog.map(\.title)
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

    @Test func everyStarterHasATitle() {
        for starter in StarterChecklistItem.catalog {
            #expect(!starter.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    @Test func everyStarterHasAValidCueTime() {
        for starter in StarterChecklistItem.catalog {
            let hour = try! #require(starter.cueTime.hour)
            let minute = try! #require(starter.cueTime.minute)
            #expect((0...23).contains(hour))
            #expect((0...59).contains(minute))
        }
    }

    @Test func starterIdsAreStableAndUnique() {
        let ids = StarterChecklistItem.catalog.map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { !$0.isEmpty })
    }
}
