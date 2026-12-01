import Foundation

/// Driver ranks, earned with miles. Thresholds live here and nowhere else, so they are easy to
/// retune as content grows.
///
/// Pegged to leg milestones, a little below the all-stars total there (few drivers three-star
/// everything). With every star (Step 11 content): the Driveway holds 440 miles, Legs 0–2 2,480,
/// Legs 0–5 5,200 and Legs 0–8 7,840. **Shell Nomad is still provisional** until the last legs
/// exist (Steps 13 and 14).
enum Rank: Int, CaseIterable, Comparable, Sendable {
    case passenger, navigator, driver, mechanic, roadCaptain, shellNomad

    var title: String {
        switch self {
        case .passenger: "Passenger"
        case .navigator: "Navigator"
        case .driver: "Driver"
        case .mechanic: "Mechanic"
        case .roadCaptain: "Road Captain"
        case .shellNomad: "Shell Nomad"
        }
    }

    var minimumMiles: Int {
        switch self {
        case .passenger: 0
        case .navigator: 400       // about the end of the Driveway (440 with every star)
        case .driver: 2300         // about the end of Pipeline Pass (2,480 with every star)
        case .mechanic: 4900       // about the end of Fork Junction (5,200 with every star)
        case .roadCaptain: 7400    // about the end of the Sed & Awk Badlands (7,840 with every star)
        case .shellNomad: 12000    // about the end of The Coast (12,280 with every star; the optional Research Rig is extra)
        }
    }

    var symbol: String {
        switch self {
        case .passenger: "person.fill"
        case .navigator: "map.fill"
        case .driver: "steeringwheel"
        case .mechanic: "wrench.adjustable.fill"
        case .roadCaptain: "star.circle.fill"
        case .shellNomad: "sun.horizon.fill"
        }
    }

    var next: Rank? { Rank(rawValue: rawValue + 1) }

    static func forMiles(_ miles: Int) -> Rank {
        allCases.last { miles >= $0.minimumMiles } ?? .passenger
    }

    /// 0–1 progress from this rank's threshold to the next (1 at the top rank).
    static func progress(miles: Int) -> Double {
        let rank = forMiles(miles)
        guard let next = rank.next else { return 1 }
        return Double(miles - rank.minimumMiles) / Double(next.minimumMiles - rank.minimumMiles)
    }

    static func < (a: Rank, b: Rank) -> Bool { a.rawValue < b.rawValue }
}
