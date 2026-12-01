import Foundation
import Testing
@testable import ExitZero

/// Step 12: the Campfire (review cards from review.json, and the model's review queue).
@MainActor
struct Step12Tests {
    @Test func everyFinishedLegHasReviewCards() throws {
        let library = try ContentLibrary.loadBundled()
        for leg in library.legs.prefix(12) {
            #expect(leg.reviewCards.count >= 6, "\(leg.name) has \(leg.reviewCards.count) cards")
            let kinds = Set(leg.reviewCards.map(\.kind))
            #expect(kinds.contains(.fill), "\(leg.name) has no fill cards")
        }
        let all = library.legs.flatMap(\.reviewCards)
        #expect(Set(all.map(\.id)).count == all.count)
        for card in all where card.kind == .fill {
            let first = try #require(card.answers.first)
            #expect(card.accepts(first))
            #expect(card.filledCode?.contains(ReviewCard.blank) == false)
        }
    }

    @Test func cardsAreCollectedByClearingAndScheduledByAnswering() {
        var leg = Fixture.leg(0, [Fixture.level("a1"), Fixture.level("a2")])
        leg.reviewCards = [
            ReviewCard(id: "c1", kind: .fill, levelID: "a1", prompt: "Where am I?", code: "___", answers: ["pwd"]),
            ReviewCard(id: "c2", kind: .fill, levelID: "a2", prompt: "Up one.", code: "cd ___", answers: [".."]),
        ]
        let model = GameModel(store: .temporary(), legs: [leg])
        model.now = { Fixture.date(2026, 12, 1) }
        #expect(model.reviewCards.isEmpty)
        #expect(model.allReviewCardCount == 2)

        let score = StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2)
        _ = model.recordClear(level: leg.levels[0], score: score)
        #expect(model.reviewCards.map(\.id) == ["c1"])
        let queue = model.reviewQueue()
        #expect(queue.map(\.id) == ["c1"])

        let state = model.recordReview(queue[0], correct: true)
        #expect(state.box >= 1)
        #expect(model.reviewedToday == 1)
        #expect(model.cardState(queue[0]) == state)
        #expect(model.reviewQueue().isEmpty)          // not due again today
        #expect(model.reviewAhead().map(\.id) == ["c1"])
    }
}
