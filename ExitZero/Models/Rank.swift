import Foundation

/// Driver ranks, earned with miles. Thresholds live here and nowhere else, so they are easy to
/// retune as content grows.
///
/// **Provisional:** there is no content yet, so these numbers are placeholders. As in Sample
/// Space, peg them to leg milestones once the levels exist (a little below the all-stars total
/// at each milestone, since few drivers three-star everything).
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
        case .navigator: 400
        case .driver: 2500
        case .mechanic: 5500
        case .roadCaptain: 9000
        case .shellNomad: 15000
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
