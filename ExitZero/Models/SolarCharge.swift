import Foundation

/// The van's house battery and the practice streak, worked out from the days you practised.
/// (Ported from Sample Space's `FuelState`; same rules, new name.)
///
/// - A practice day is a day you pressed **Check** on a level or answered a Campfire card.
/// - Practising charges the battery to 100% and adds one day to the streak.
/// - Each day away drains 25%. Today only counts as missed once it is over.
/// - Run flat (four days away in a row) and the streak starts again next time you practise.
///   Miles, stars and badges are never lost: a missed day costs charge, not progress.
struct SolarCharge: Equatable, Sendable {
    static let drainPerMissedDay = 0.25

    /// 0–1.
    var charge: Double
    /// Practice days in the current run.
    var streak: Int
    var bestStreak: Int
    var practisedToday: Bool

    static let empty = SolarCharge(charge: 1, streak: 0, bestStreak: 0, practisedToday: false)

    static func compute(practiceDays: [String], today: Date = .now, calendar: Calendar = .current) -> SolarCharge {
        let days = Set(practiceDays.compactMap { DayKey.dayNumber($0, calendar: calendar) }).sorted()
        guard !days.isEmpty else { return .empty }
        let todayNumber = DayKey.dayNumber(for: today, calendar: calendar)

        var charge = 1.0, streak = 0, best = 0
        var previous: Int?
        for day in days where day <= todayNumber {
            if let previous {
                charge -= drainPerMissedDay * Double(day - previous - 1)
                if charge <= 0 { streak = 0 }
            }
            charge = 1
            streak += 1
            best = max(best, streak)
            previous = day
        }
        guard let last = previous else { return .empty }
        // Days missed since the last practice, not counting today.
        charge -= drainPerMissedDay * Double(max(0, todayNumber - last - 1))
        if charge <= 0 {
            charge = 0
            streak = 0
        }
        return SolarCharge(charge: charge, streak: streak, bestStreak: best, practisedToday: last == todayNumber)
    }
}
