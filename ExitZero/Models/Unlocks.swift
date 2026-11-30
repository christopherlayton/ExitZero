import Foundation

/// Which legs and levels are open, worked out from the levels cleared.
/// (Ported from Sample Space; sectors became legs.)
///
/// - Leg 0 is always open. Each later leg opens when the one before it is complete (it has
///   levels and all are cleared). A leg whose levels aren't written yet blocks the ones after it
///   until it gets content. A leg you have already cleared a level in stays open, so adding
///   levels to an earlier leg never locks away progress.
/// - In an open leg the first level is open; clearing a level opens the ones it `unlocks`
///   (by default the next level in its leg). Cleared levels stay open.
/// - An optional leg (the Research Rig) doesn't hold up anything after it.
struct UnlockState: Equatable, Sendable {
    var legStatus: [Int: LegStatus]
    var openLevels: Set<String>

    static func compute(legs: [Leg], cleared: Set<String>) -> UnlockState {
        var statuses: [Int: LegStatus] = [:]
        var open = Set<String>()

        // Targets unlocked by cleared levels, anywhere in the curriculum.
        var unlockedTargets = Set<String>()
        for leg in legs {
            for (index, level) in leg.levels.enumerated() where cleared.contains(level.id) {
                if let targets = level.unlocks {
                    unlockedTargets.formUnion(targets)
                } else if leg.levels.indices.contains(index + 1) {
                    unlockedTargets.insert(leg.levels[index + 1].id)
                }
            }
        }

        var previousComplete = true
        for leg in legs {
            let complete = !leg.levels.isEmpty && leg.levels.allSatisfy { cleared.contains($0.id) }
            let started = leg.levels.contains { cleared.contains($0.id) }
            guard previousComplete || started else {
                statuses[leg.id] = .locked
                continue
            }
            statuses[leg.id] = complete ? .completed : .current
            for (index, level) in leg.levels.enumerated()
            where index == 0 || cleared.contains(level.id) || unlockedTargets.contains(level.id) {
                open.insert(level.id)
            }
            if !leg.isOptional { previousComplete = complete }
        }
        return UnlockState(legStatus: statuses, openLevels: open)
    }
}
