import AppKit
import Foundation
import Testing
@testable import ExitZero

extension ProgressStore {
    /// A progress file in a fresh temporary folder, so tests never touch the real save.
    static func temporary() -> ProgressStore {
        ProgressStore(url: FileManager.default.temporaryDirectory
            .appending(path: "ExitZeroTests-\(UUID().uuidString)/progress.json"))
    }
}

/// Small legs and levels for unlock and badge tests.
enum Fixture {
    static func level(_ id: String, unlocks: [String]? = nil, type: LevelType = .script,
                      shell: ShellKind = .bash, steps: [LongHaulStep]? = nil) -> Level {
        Level(id: id, title: id, summary: "", type: type, shell: shell, miles: 50, par: 2, hints: ["h1", "h2"],
              unlocks: unlocks, steps: steps)
    }

    static func leg(_ id: Int, _ levels: [Level], optional: Bool = false) -> Leg {
        Leg(id: id, name: "L\(id)", skills: "", concepts: "", mapPosition: .zero, isOptional: optional,
            postcard: Postcard(title: "P\(id)", place: "Somewhere", text: "…"), levels: levels)
    }

    static func cleared(_ ids: [String], stars: Int = 3, noHints: Bool = true) -> DriverProgress {
        var progress = DriverProgress()
        for id in ids {
            progress.levels[id] = LevelProgress(bestStars: stars, firstCleared: .now, lastCleared: .now,
                                                clearedWithoutHints: noHints)
        }
        return progress
    }

    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return c
    }

    static func date(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }
}

@Suite("Unlocking")
struct UnlockTests {
    let legs = [
        Fixture.leg(0, [Fixture.level("a1"), Fixture.level("a2"), Fixture.level("a3")]),
        Fixture.leg(1, [Fixture.level("b1"), Fixture.level("b2")]),
        Fixture.leg(2, [Fixture.level("c1")], optional: true),
        Fixture.leg(3, [Fixture.level("d1")]),
        Fixture.leg(4, []),
        Fixture.leg(5, [Fixture.level("f1")]),
    ]

    @Test func newDriverHasOnlyTheFirstLevelOpen() {
        let state = UnlockState.compute(legs: legs, cleared: [])
        #expect(state.openLevels == ["a1"])
        #expect(state.legStatus[0] == .current)
        #expect(state.legStatus[1] == .locked)
    }

    @Test func clearingOpensTheNextLevelAndCompletingOpensTheNextLeg() {
        var state = UnlockState.compute(legs: legs, cleared: ["a1"])
        #expect(state.openLevels == ["a1", "a2"])
        state = UnlockState.compute(legs: legs, cleared: ["a1", "a2", "a3"])
        #expect(state.legStatus[0] == .completed)
        #expect(state.legStatus[1] == .current)
        #expect(state.openLevels.contains("b1"))
    }

    @Test func optionalLegDoesNotBlockTheRoad() {
        let state = UnlockState.compute(legs: legs, cleared: ["a1", "a2", "a3", "b1", "b2"])
        #expect(state.legStatus[2] == .current)
        #expect(state.legStatus[3] == .current)
    }

    @Test func aLegWithNoLevelsBlocksTheLegsAfterIt() {
        let state = UnlockState.compute(legs: legs, cleared: ["a1", "a2", "a3", "b1", "b2", "d1"])
        #expect(state.legStatus[4] == .current)
        #expect(state.legStatus[5] == .locked)
    }

    @Test func explicitUnlocksAreFollowed() {
        let legs = [Fixture.leg(0, [Fixture.level("x", unlocks: ["z"]), Fixture.level("y"), Fixture.level("z")])]
        let state = UnlockState.compute(legs: legs, cleared: ["x"])
        #expect(state.openLevels == ["x", "z"])
    }
}

@Suite("Solar charge and streak")
struct SolarChargeTests {
    let cal = Fixture.calendar

    @Test func noPracticeIsAFullBatteryAndNoStreak() {
        #expect(SolarCharge.compute(practiceDays: [], today: Fixture.date(2026, 12, 1), calendar: cal) == .empty)
    }

    @Test func consecutiveDaysBuildAStreak() {
        let s = SolarCharge.compute(practiceDays: ["2026-12-01", "2026-12-02", "2026-12-03"],
                                    today: Fixture.date(2026, 12, 3), calendar: cal)
        #expect(s.streak == 3)
        #expect(s.charge == 1)
        #expect(s.practisedToday)
    }

    @Test func eachMissedDayDrainsAQuarterAndTodayIsNotMissedYet() {
        let days = ["2026-12-01"]
        #expect(SolarCharge.compute(practiceDays: days, today: Fixture.date(2026, 12, 2), calendar: cal).charge == 1)
        #expect(SolarCharge.compute(practiceDays: days, today: Fixture.date(2026, 12, 3), calendar: cal).charge == 0.75)
        #expect(SolarCharge.compute(practiceDays: days, today: Fixture.date(2026, 12, 5), calendar: cal).charge == 0.25)
    }

    @Test func fourDaysAwayRunsFlatAndRestartsTheStreak() {
        let flat = SolarCharge.compute(practiceDays: ["2026-12-01", "2026-12-02"],
                                       today: Fixture.date(2026, 12, 7), calendar: cal)
        #expect(flat.charge == 0)
        #expect(flat.streak == 0)
        #expect(flat.bestStreak == 2)
        let back = SolarCharge.compute(practiceDays: ["2026-12-01", "2026-12-02", "2026-12-07"],
                                       today: Fixture.date(2026, 12, 7), calendar: cal)
        #expect(back.streak == 1)
        #expect(back.charge == 1)
    }

    @Test func threeDaysAwayKeepsTheStreak() {
        let s = SolarCharge.compute(practiceDays: ["2026-12-01", "2026-12-05"],
                                    today: Fixture.date(2026, 12, 5), calendar: cal)
        #expect(s.streak == 2)
    }
}

@Suite("Ranks, stars and miles")
struct ScoringTests {
    @Test func ranksRiseWithMiles() {
        let thresholds = Rank.allCases.map(\.minimumMiles)
        #expect(thresholds == thresholds.sorted())
        #expect(Rank.forMiles(0) == .passenger)
        #expect(Rank.forMiles(Rank.navigator.minimumMiles) == .navigator)
        #expect(Rank.forMiles(1_000_000) == .shellNomad)
        #expect(Rank.progress(miles: 1_000_000) == 1)
        #expect(Rank.allCases.map(\.title) == ["Passenger", "Navigator", "Driver", "Mechanic", "Road Captain", "Shell Nomad"])
    }

    @Test func starsFollowTheRules() {
        #expect(StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2).stars == 3)
        #expect(StarScore(passed: true, hintsUsed: 1, solutionShown: false, checkAttempts: 1, par: 2).stars == 2)
        #expect(StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 3, par: 2).stars == 2)
        #expect(StarScore(passed: true, hintsUsed: 0, solutionShown: true, checkAttempts: 1, par: 2).stars == 1)
        #expect(StarScore(passed: false, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2).stars == 0)
    }

    @Test func milesCountBonusStars() {
        let level = Fixture.level("a")
        #expect(Miles.value(of: level, stars: 0) == 0)
        #expect(Miles.value(of: level, stars: 1) == 50)
        #expect(Miles.value(of: level, stars: 3) == 70)
    }
}

@Suite("Badges")
struct BadgeTests {
    @Test func everyBadgeHasAUniqueIDAndARealSymbol() {
        #expect(Set(Badge.all.map(\.id)).count == Badge.all.count)
        #expect(Badge.all.count == 12)
        for badge in Badge.all {
            #expect(NSImage(systemSymbolName: badge.symbol, accessibilityDescription: nil) != nil, "\(badge.symbol)")
        }
        for rank in Rank.allCases {
            #expect(NSImage(systemSymbolName: rank.symbol, accessibilityDescription: nil) != nil, "\(rank.symbol)")
        }
    }

    @Test func legBadgesComeFromProgress() {
        let legs = [Fixture.leg(3, [Fixture.level("q1"), Fixture.level("q2", shell: .bash3)]),
                    Fixture.leg(10, [Fixture.level("dot")])]
        var progress = Fixture.cleared(["q1"])
        var earned = Badge.earned(by: progress, legs: legs, clearedAt: nil)
        #expect(earned.isEmpty)

        progress = Fixture.cleared(["q1", "q2", "dot"], stars: 2)
        earned = Badge.earned(by: progress, legs: legs, clearedAt: nil)
        #expect(earned == ["leg-complete", "quote-whisperer", "bash-archaeologist", "dotfile-decorator"])

        progress = Fixture.cleared(["q1", "q2"], stars: 3)
        #expect(Badge.earned(by: progress, legs: legs, clearedAt: nil).contains("full-tank"))
    }

    @Test func nightDriverHours() {
        let cal = Fixture.calendar
        #expect(Badge.isNight(Fixture.date(2026, 12, 1, hour: 23), calendar: cal))
        #expect(Badge.isNight(Fixture.date(2026, 12, 1, hour: 4), calendar: cal))
        #expect(!Badge.isNight(Fixture.date(2026, 12, 1, hour: 5), calendar: cal))
        #expect(!Badge.isNight(Fixture.date(2026, 12, 1, hour: 21), calendar: cal))
    }
}

@Suite("Saving progress")
struct SaveTests {
    @Test func aSaveWithMissingKeysStillLoads() throws {
        let json = #"{"version": 1, "levels": {"a": {"bestStars": 2, "firstCleared": "2026-11-30T12:00:00Z", "lastCleared": "2026-11-30T12:00:00Z", "clears": 1, "clearedWithoutHints": true}}}"#
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let progress = try decoder.decode(DriverProgress.self, from: Data(json.utf8))
        #expect(progress.levels["a"]?.bestStars == 2)
        #expect(progress.review == ReviewRecord())
        #expect(progress.drafts.isEmpty)
    }

    @Test func roundTripAndUnreadableFilesAreMovedAside() throws {
        let store = ProgressStore.temporary()
        var progress = Fixture.cleared(["a"])
        progress.practiceDays = ["2026-11-30"]
        progress.levels["a"]?.firstCleared = Date(timeIntervalSince1970: 1_800_000_000)
        progress.levels["a"]?.lastCleared = Date(timeIntervalSince1970: 1_800_000_000)
        try store.save(progress)
        #expect(store.load().progress == progress)

        try Data("not json".utf8).write(to: store.url)
        let loaded = store.load()
        #expect(loaded.progress == DriverProgress())
        #expect(loaded.problem != nil)
        let folder = store.url.deletingLastPathComponent()
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(names.contains { $0.hasPrefix("progress.unreadable-") })
    }
}

@Suite("Game model")
@MainActor
struct GameModelTests {
    @Test func theBundledContentHasEveryLegOfThePlan() {
        let model = GameModel(store: .temporary())
        #expect(model.loadError == nil)
        let legs = model.legs
        #expect(legs.map(\.id) == Array(0...14))
        #expect(legs.filter(\.isOptional).map(\.name) == ["Research Rig"])
        #expect(legs.allSatisfy { (0...1).contains($0.mapPosition.x) && (0...1).contains($0.mapPosition.y) })
        #expect(legs.allSatisfy { !$0.briefing.isEmpty })
        #expect(legs.first?.status == .current)
        #expect(model.currentLegID == 0)
    }

    @Test func clearingALevelRecordsStarsMilesUnlocksAndPostcard() {
        let legs = [Fixture.leg(0, [Fixture.level("a1"), Fixture.level("a2")]), Fixture.leg(1, [Fixture.level("b1")])]
        let model = GameModel(store: .temporary(), legs: legs)
        model.now = { Fixture.date(2026, 12, 1) }
        let session = model.session(for: legs[0].levels[0])
        session.recordCheck([CheckResult(label: "x", passed: false)])
        #expect(session.completion == nil)
        session.recordCheck([CheckResult(label: "x", passed: true)])
        #expect(session.completion?.score.stars == 3)
        #expect(session.completion?.outcome.milesGained == 70)
        #expect(session.completion?.outcome.opened == ["a2"])
        #expect(model.progress.practiceDays == ["2026-12-01"])

        let second = model.session(for: legs[0].levels[1])
        second.showHint()
        second.recordCheck([CheckResult(label: "x", passed: true)])
        #expect(second.completion?.score.stars == 2)
        #expect(second.completion?.outcome.recoveredPostcard?.title == "P0")
        #expect(second.completion?.outcome.opened == ["L1", "b1"])
        #expect(model.progress.badges["leg-complete"] != nil)
        #expect(model.currentLegID == 1)
    }

    @Test func longHaulStepsPassInOrder() {
        let results = [CheckResult(label: "1", passed: true, step: 1), CheckResult(label: "2", passed: false, step: 2),
                       CheckResult(label: "3", passed: true, step: 3)]
        #expect(LevelSession.stepsPassed(results, stepCount: 3) == 1)
    }
}

@Suite("Campfire fill answers")
struct FillAnswerTests {
    let card = ReviewCard(id: "c", kind: .fill, levelID: "l", prompt: "", code: "echo ___",
                          answers: ["\"$name\""])

    @Test func curlyQuotesAndOuterSpacesAreForgiven() {
        #expect(card.accepts("\u{201C}$name\u{201D}"))
        #expect(card.accepts("  \"$name\"  "))
    }

    @Test func quoteKindAndSpacingThatChangesMeaningAreNot() {
        #expect(!card.accepts("'$name'"))
        #expect(!card.accepts("$name"))
        #expect(ReviewCard.normalise("a=1") != ReviewCard.normalise("a = 1"))
        #expect(ReviewCard.normalise("ls   -la") == ReviewCard.normalise("ls -la"))
        #expect(ReviewCard.normalise("echo 'a   b'") != ReviewCard.normalise("echo 'a b'"))
        #expect(ReviewCard.normalise(#"echo "a \"  b""#) == #"echo "a \"  b""#)
    }

    @Test func whichToolCardsUseToolKeys() throws {
        let json = #"{"cards": [{"id": "t", "level": "l", "type": "which_tool", "prompt": "Keep lines with Utah", "answer": "grep", "options": ["sed", "grep"]}]}"#
        let file = try JSONDecoder().decode(ReviewFile.self, from: Data(json.utf8))
        let cards = try file.reviewCards(levelIDs: ["l"]).get()
        #expect(cards.first?.choices == ["sed", "grep"])
        #expect(cards.first?.answer == 1)
    }
}

@Suite("Editor and lessons")
@MainActor
struct EditorTests {
    @Test func returnIndentsAfterLinesThatOpenABlock() {
        let chars: Set<Character> = ["{", "("], words: Set<String> = ["then", "do", "else", "in"]
        for line in ["if [ -f x ]; then", "for f in *.txt; do", "main() {", "case \"$1\" in", "else"] {
            #expect(ShellTextView.opensBlock(line, characters: chars, words: words), "\(line)")
        }
        for line in ["echo done", "fi", "# then", "echo hi"] {
            #expect(!ShellTextView.opensBlock(line, characters: chars, words: words), "\(line)")
        }
    }

    @Test func lessonMarkdownSplitsIntoBlocks() {
        let blocks = MarkdownBlock.parse("# Title\n\nSome text\nmore.\n\n```bash\nls -la\n```\n\n{{tree}}\n\n| a | b |\n|---|---|\n| `x \\| y` | 2 |")
        #expect(blocks == [.heading(level: 1, text: "Title"), .paragraph("Some text more."),
                           .code("ls -la", language: "bash"), .placeholder("tree"),
                           .table(header: ["a", "b"], rows: [["`x | y`", "2"]])])
    }

    @Test func skyIsDarkestAtMidnight() {
        #expect(SkyView.colors(phase: 0).night == 0)
        #expect(SkyView.colors(phase: 0.5).night == 1)
        #expect(SkyView.colors(phase: 1.0).night == 0)
    }
}
