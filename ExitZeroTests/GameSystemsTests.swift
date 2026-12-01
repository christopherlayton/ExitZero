import Foundation
import Testing
@testable import ExitZero

@Suite("Game systems")
@MainActor
struct GameSystemsTests {
    private func result(exit: Int = 0, reruns: String = "[]", badges: String = "[]",
                        checks: String = "[]") throws -> ShellRunResult {
        let json = """
            {"status": "ok", "message": null, "exit_code": \(exit), "signal": null, "duration": 0.1,
             "stdout": "", "stderr": "", "stdout_bytes": 0, "stderr_bytes": 0, "stdout_truncated": false,
             "stderr_truncated": false, "interleaved": [], "trace": [], "state": {"skipped": true, "reason": "x"},
             "tree_before": [], "tree_after": [], "files": {}, "mocks": [], "checks": \(checks),
             "reruns": \(reruns), "badges": \(badges), "passed": true, "run_folder": null}
            """
        return try JSONDecoder().decode(ShellRunResult.self, from: Data(json.utf8))
    }

    @Test func runBadgesComeFromTheCodeAndWhatTheChecksRan() throws {
        let level = Fixture.level("a")
        #expect(Badge.earnedFromRun(level: level, code: "ls | wc -l", result: nil) == ["first-pipe"])
        #expect(Badge.earnedFromRun(level: level, code: "true || false; echo 'a | b' # x | y", result: nil).isEmpty)

        let spaced = try result(reruns: #"[{"args": ["my photo.jpg"], "status": "ok", "exit": 0}]"#)
        #expect(Badge.earnedFromRun(level: level, code: "echo", result: spaced) == ["exit-zero", "spaces-survivor"])

        let oneFailed = try result(reruns: #"[{"args": ["a b"], "status": "ok", "exit": 1}]"#)
        #expect(Badge.earnedFromRun(level: level, code: "echo", result: oneFailed).isEmpty)
        #expect(Badge.earnedFromRun(level: level, code: "echo", result: try result()).isEmpty)   // no hidden tests

        let asked = try result(badges: #"["safe-hands", "leg-complete", "made-up"]"#)
        #expect(Badge.earnedFromRun(level: level, code: "echo", result: asked) == ["safe-hands"])

        let haul = Fixture.level("h", type: .longHaul)
        let clean = try result(checks: #"[{"label": "ShellCheck finds no problems", "passed": true}]"#)
        #expect(Badge.earnedFromRun(level: haul, code: "echo", result: clean).contains("clean-inspection"))
        #expect(!Badge.earnedFromRun(level: level, code: "echo", result: clean).contains("clean-inspection"))
    }

    @Test func clearingWithAPipeAwardsFirstPipeOnce() throws {
        let legs = [Fixture.leg(0, [Fixture.level("a1"), Fixture.level("a2")])]
        let model = GameModel(store: .temporary(), legs: legs)
        model.now = { Fixture.date(2026, 12, 1) }
        let score = StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2)
        let first = model.recordClear(level: legs[0].levels[0], score: score, code: "ls | sort")
        #expect(first.newBadges.map(\.id).contains("first-pipe"))
        let again = model.recordClear(level: legs[0].levels[1], score: score, code: "ls | sort")
        #expect(!again.newBadges.map(\.id).contains("first-pipe"))
        #expect(model.progress.badges["first-pipe"] != nil)
    }

    @Test func progressAndDraftsSurviveARestartAndResetClearsThem() async throws {
        let store = ProgressStore.temporary()
        let legs = [Fixture.leg(0, [Fixture.level("a1"), Fixture.level("a2")])]
        do {
            let model = GameModel(store: store, legs: legs)
            model.now = { Fixture.date(2026, 12, 1) }
            let session = model.session(for: legs[0].levels[0])
            session.code = "echo draft"
            session.recordCheck([CheckResult(label: "x", passed: true)])
            model.save()
        }
        let reopened = GameModel(store: store, legs: legs)
        #expect(reopened.bestStars("a1") == 3)
        #expect(reopened.session(for: legs[0].levels[0]).code == "echo draft")
        #expect(reopened.isOpen(legs[0].levels[1]))
        reopened.resetProgress()
        #expect(reopened.bestStars("a1") == nil)
        #expect(GameModel(store: store, legs: legs).progress == DriverProgress())
    }

    @Test func aRankUpIsReported() {
        let legs = [Fixture.leg(0, [Level(id: "big", title: "Big", summary: "", type: .script, miles: 500, par: 2,
                                          hints: [], unlocks: nil)])]
        let model = GameModel(store: .temporary(), legs: legs)
        let score = StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2)
        let outcome = model.recordClear(level: legs[0].levels[0], score: score)
        #expect(outcome.rankUp == .navigator)
        #expect(outcome.milesGained == 520)
    }
}

extension ShellEngineTests {
    @MainActor @Test func aRealCheckWithHiddenTestsEarnsExitZero() async throws {
        let legs = [Fixture.leg(0, [Level(id: "hidden", title: "Hidden", summary: "", type: .script, miles: 50,
                                          par: 2, hints: [], unlocks: nil,
                                          starterCode: "", solutionCode: "",
                                          checkCode: "expect_exit 0\nrun_script --args \"my photo.jpg\"\nexpect_stdout \"my photo.jpg\"")])]
        let model = GameModel(store: .temporary(), legs: legs)
        let session = model.session(for: legs[0].levels[0])
        session.code = "printf '%s\\n' \"$1\""
        session.check()
        await session.waitForRun()
        let ids = session.completion?.outcome.newBadges.map(\.id) ?? []
        #expect(ids.contains("exit-zero"))
        #expect(ids.contains("spaces-survivor"))
    }
}
