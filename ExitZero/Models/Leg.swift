import SwiftUI

enum LegStatus: Sendable {
    case locked, current, completed
}

/// One leg of the road trip: a stop on the Road Atlas holding a run of levels, loaded from
/// `Content/leg-NN-slug/leg.json` by `ContentLibrary`.
struct Leg: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let skills: String
    let concepts: String
    /// Position on the atlas, in 0–1 coordinates.
    let mapPosition: CGPoint
    var isOptional = false
    /// Story: shown on arrival (leg panel), from `briefing` in leg.json.
    var briefing = ""
    /// Story: the Postcard recovered when every level in the leg is cleared.
    var postcard: Postcard?
    /// Levels in play order.
    var levels: [Level] = []
    /// Hand-written Campfire cards from review.json (quiz questions are added by the loader).
    var reviewCards: [ReviewCard] = []
    /// Set from saved progress by `GameModel` (see `UnlockState`).
    var status: LegStatus = .locked

    var totalMiles: Int { levels.reduce(0) { $0 + $1.miles } }
    var label: String { isOptional ? "Optional leg" : "Leg \(id)" }
}

/// One of Mags's Postcards, recovered by completing a leg. See STORY.md.
struct Postcard: Hashable, Sendable, Decodable {
    let title: String
    let place: String
    let text: String
}

/// Player stats shown in the HUD, worked out from saved progress by `GameModel`.
struct PlayerSnapshot: Sendable {
    var rank = Rank.passenger
    var miles = 0
    var stars = 0
    /// House battery, 0–1.
    var charge = 1.0
    var streak = 0
}
