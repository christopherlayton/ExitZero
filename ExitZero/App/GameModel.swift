import Foundation
import Observation

/// App-wide state: the legs and levels, navigation, and the driver's saved progress (stars,
/// miles, rank, solar charge and streak, badges, unlocked levels and code drafts).
/// (Ported from Sample Space with the R engine and Workbench taken out.)
///
/// Content comes from the `Content/` folder in the app bundle (`ContentLibrary`).
@MainActor @Observable
final class GameModel {
    /// The legs as loaded, without status.
    private(set) var content: [Leg]
    /// Why the content couldn't be loaded, if it couldn't (shown on the Road Atlas).
    private(set) var loadError: String?
    /// Runs code in the sandbox (nil, with `engineError` saying why, if the runner is missing).
    let engine: ShellEngine?
    /// Help ▸ Welcome Tour (the tour also opens by itself on first launch).
    var showWelcome = false
    /// The Scratch Camp keeps its shell and script while the app runs.
    @ObservationIgnored private(set) lazy var scratchCamp = ScratchCamp(engine: engine)
    let engineError: String?
    /// Level ids pushed on top of the Road Atlas (level screens arrive in Step 4).
    var path: [String] = []

    private(set) var progress: DriverProgress
    private(set) var unlocks = UnlockState(legStatus: [:], openLevels: [])
    /// A problem reading or writing the progress file, shown in the Logbook.
    private(set) var progressProblem: String?
    /// Badges earned outside the completion card, waiting to be shown as toasts.
    var toasts: [Badge] = []

    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private var sessions: [String: LevelSession] = [:]
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    /// The current time; tests replace it to play across several days.
    @ObservationIgnored var now: () -> Date = { .now }

    /// Loads the bundled content, unless `legs` are given (tests).
    init(store: ProgressStore = .standard, legs: [Leg]? = nil) {
        self.store = store
        let loaded = store.load()
        progress = loaded.progress
        progressProblem = loaded.problem
        if let legs {
            content = legs
        } else {
            do {
                content = try ContentLibrary.loadBundled().legs
            } catch {
                content = []
                loadError = error.localizedDescription
            }
        }
        do {
            engine = try ShellEngine.bundled()
            engineError = nil
        } catch {
            engine = nil
            engineError = error.localizedDescription
        }
        refreshUnlocks()
    }

    // MARK: Reading state

    /// Legs with their status from progress.
    var legs: [Leg] {
        content.map { leg in
            var leg = leg
            leg.status = unlocks.legStatus[leg.id] ?? .locked
            return leg
        }
    }

    var allLevels: [Level] { content.flatMap(\.levels) }
    var miles: Int { Miles.total(progress, levels: allLevels) }
    var rank: Rank { Rank.forMiles(miles) }
    var solar: SolarCharge { SolarCharge.compute(practiceDays: progress.practiceDays, today: now()) }

    var player: PlayerSnapshot {
        let solar = self.solar
        return PlayerSnapshot(rank: rank, miles: miles, stars: progress.totalStars, charge: solar.charge,
                              streak: solar.streak)
    }

    /// The leg the van is parked at: the first leg in play that isn't complete, else the last
    /// one completed.
    var currentLegID: Int? {
        let legs = self.legs.filter { !$0.isOptional }
        return (legs.first { $0.status == .current } ?? legs.last { $0.status == .completed })?.id
    }

    func bestStars(_ levelID: String) -> Int? { progress.levels[levelID]?.bestStars }

    func level(id: String) -> Level? { allLevels.first { $0.id == id } }

    func leg(containing level: Level) -> Leg? {
        legs.first { $0.levels.contains { $0.id == level.id } }
    }

    func isOpen(_ level: Level) -> Bool { unlocks.openLevels.contains(level.id) }

    // MARK: Sessions

    /// The level's working state, kept while the app is open so leaving and coming back keeps
    /// your hint count. Code drafts are also saved to disk.
    func session(for level: Level) -> LevelSession {
        if let existing = sessions[level.id] { return existing }
        let session = LevelSession(level: level, engine: engine, engineError: engineError,
                                   draft: progress.drafts[level.id])
        session.model = self
        sessions[level.id] = session
        return session
    }

    // MARK: Recording play

    /// What clearing a level changed, for the completion card.
    struct ClearOutcome: Equatable {
        var firstClear: Bool
        var milesGained: Int
        var previousBest: Int?
        var rankUp: Rank?
        var newBadges: [Badge]
        /// Names of levels and legs this clear opened.
        var opened: [String]
        /// The Postcard recovered, when this clear completed its leg for the first time.
        var recoveredPostcard: Postcard? = nil
    }

    /// A press of Check (or a quiz answer locked in) counts as practice for today.
    func recordCheck() {
        if markPractisedToday() { save() }
    }

    /// Adds today to the practice days. Returns whether it was new.
    private func markPractisedToday() -> Bool {
        let today = DayKey.key(for: now())
        guard !progress.practiceDays.contains(today) else { return false }
        progress.practiceDays.append(today)
        progress.practiceDays.sort()
        return true
    }

    /// `code` and `runResult` (the clearing Check's run) decide the run-based badges.
    func recordClear(level: Level, score: StarScore, code: String = "", runResult: ShellRunResult? = nil) -> ClearOutcome {
        let date = now()
        let oldMiles = miles
        let oldRank = rank
        let oldOpen = unlocks.openLevels
        let oldStatus = unlocks.legStatus
        let previous = progress.levels[level.id]

        var record = previous ?? LevelProgress(bestStars: 0, firstCleared: date, lastCleared: date, clears: 0,
                                               clearedWithoutHints: false)
        record.bestStars = max(record.bestStars, score.stars)
        record.lastCleared = date
        record.clears += 1
        record.clearedWithoutHints = record.clearedWithoutHints || score.noHints
        progress.levels[level.id] = record
        refreshUnlocks()

        var newBadges: [Badge] = []
        let earned = Badge.earned(by: progress, legs: content, clearedAt: date)
            .union(level.type.isQuiz ? [] : Badge.earnedFromRun(level: level, code: code, result: runResult))
        for badge in Badge.all where earned.contains(badge.id) {
            if let new = award(badge.id) { newBadges.append(new) }
        }

        var opened: [String] = []
        for leg in legs where oldStatus[leg.id] == .locked && leg.status != .locked {
            opened.append(leg.name)
        }
        for id in unlocks.openLevels.subtracting(oldOpen).sorted() {
            if let title = self.level(id: id)?.title { opened.append(title) }
        }
        let completedNow = leg(containing: level)
            .flatMap { oldStatus[$0.id] != .completed && $0.status == .completed ? $0 : nil }

        save()
        let newRank = rank
        return ClearOutcome(firstClear: previous == nil, milesGained: miles - oldMiles,
                            previousBest: previous?.bestStars, rankUp: newRank > oldRank ? newRank : nil,
                            newBadges: newBadges, opened: opened, recoveredPostcard: completedNow?.postcard)
    }

    /// Records a badge. Returns it if it is new.
    @discardableResult
    func award(_ id: String) -> Badge? {
        guard progress.badges[id] == nil, let badge = Badge.named(id) else { return nil }
        progress.badges[id] = now()
        save()
        return badge
    }

    func draftChanged(level: Level, code: String) {
        let draft: String? = code == level.starterCode ? nil : code
        guard progress.drafts[level.id] != draft else { return }
        progress.drafts[level.id] = draft
        saveSoon()
    }

    /// Wipes all saved progress (from the Logbook, once it has a button for it).
    func resetProgress() {
        sessions = [:]
        path = []
        toasts = []
        progress = DriverProgress()
        refreshUnlocks()
        save()
    }

    // MARK: Campfire

    /// Every card the content holds, in curriculum order: each level's quiz questions, then
    /// the hand-written cards tied to it.
    var allReviewCards: [ReviewCard] {
        content.flatMap { leg in
            leg.levels.flatMap { level in ReviewCard.fromQuiz(level) + leg.reviewCards.filter { $0.levelID == level.id } }
        }
    }

    /// Cards collected so far: those whose level has been cleared.
    var reviewCards: [ReviewCard] {
        let cleared = progress.levels
        return allReviewCards.filter { cleared[$0.levelID] != nil }
    }

    var allReviewCardCount: Int { allReviewCards.count }

    /// Today's queue: cards due, then today's new cards.
    func reviewQueue() -> [ReviewCard] {
        ReviewScheduler.queue(cards: reviewCards, record: progress.review, today: now())
    }

    /// Cards not due yet, soonest first.
    func reviewAhead(limit: Int = ReviewScheduler.dailyGoal) -> [ReviewCard] {
        ReviewScheduler.ahead(cards: reviewCards, record: progress.review, today: now(), limit: limit)
    }

    var reviewedToday: Int { progress.review.answered[DayKey.key(for: now())] ?? 0 }

    func cardState(_ card: ReviewCard) -> CardState? { progress.review.cards[card.id] }

    /// Records an answer: reschedules the card, counts it toward today's goal, counts as
    /// practice for the battery and streak, and awards any badge that earns (as a toast).
    @discardableResult
    func recordReview(_ card: ReviewCard, correct: Bool) -> CardState {
        let date = now()
        let key = DayKey.key(for: date)
        let state = ReviewScheduler.answer(progress.review.cards[card.id], correct: correct, today: date)
        progress.review.cards[card.id] = state
        progress.review.answered[key, default: 0] += 1
        if correct { progress.review.correct[key, default: 0] += 1 }
        _ = markPractisedToday()
        let earned = Badge.earned(by: progress, legs: content, clearedAt: nil)
        for badge in Badge.all where earned.contains(badge.id) {
            if let new = award(badge.id) { toasts.append(new) }
        }
        save()
        return state
    }

    // MARK: Opening levels

    func open(_ level: Level) {
        guard isOpen(level) else { return }
        path.append(level.id)
    }

    /// Replaces the current level with another, so Back still goes to the atlas.
    func replaceTop(with level: Level) {
        if path.isEmpty { path = [level.id] } else { path[path.count - 1] = level.id }
    }

    /// The level after this one in play order, if it's open.
    func nextLevel(after level: Level) -> Level? {
        let next: Level?
        if let id = level.unlocks?.first {
            next = self.level(id: id)
        } else {
            let all = allLevels
            next = all.firstIndex(of: level).flatMap { all.indices.contains($0 + 1) ? all[$0 + 1] : nil }
        }
        return next.flatMap { isOpen($0) ? $0 : nil }
    }

    // MARK: Saving

    private func refreshUnlocks() {
        unlocks = UnlockState.compute(legs: content, cleared: progress.clearedIDs)
        if Self.unlockAll {
            for leg in content where unlocks.legStatus[leg.id] == .locked {
                unlocks.legStatus[leg.id] = .current
            }
            unlocks.openLevels.formUnion(allLevels.map(\.id))
        }
    }

    /// Launch with `-UnlockAll YES` to open every leg and level, for trying out content before
    /// the legs in front of it are written. Progress is still saved as usual.
    @ObservationIgnored static var unlockAll: Bool { UserDefaults.standard.bool(forKey: "UnlockAll") }

    /// Saves now. Called after anything that matters (clears, badges, practice days).
    func save() {
        saveTask?.cancel()
        saveTask = nil
        do {
            try store.save(progress)
        } catch {
            progressProblem = "Couldn't save progress: \(error.localizedDescription)"
        }
    }

    /// Saves shortly, so typing in the editor doesn't write the file on every keystroke.
    private func saveSoon() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }
}
