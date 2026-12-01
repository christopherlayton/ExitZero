import Foundation
import Testing
@testable import ExitZero

extension ShellEngineTests {
    /// On this Mac everything the welcome tour checks for is installed.
    @MainActor @Test func systemsCheckFindsEverything() async throws {
        let check = SystemsCheck(engine: engine)
        await check.run()
        for item in check.items {
            guard case .ok = item.state else {
                Issue.record("\(item.title): \(item.state)")
                continue
            }
        }
        #expect(check.allOK)
    }

    /// A shell path set in Settings is used for runs; clearing it goes back to the usual shell.
    @Test func customShellPathIsUsed() async throws {
        let key = Preferences.bashPath
        defer { UserDefaults.standard.removeObject(forKey: key) }
        UserDefaults.standard.set("/bin/bash", forKey: key)
        let old = try await engine.run(ShellJob(shell: .bash, code: "echo ${BASH_VERSINFO[0]}"))
        #expect(old.stdout == "3\n")
        UserDefaults.standard.removeObject(forKey: key)
        let usual = try await engine.run(ShellJob(shell: .bash, code: "echo ${BASH_VERSINFO[0]}"))
        #expect(usual.stdout == "5\n")
    }
}

@Suite("Step 15: performance")
struct Step15PerformanceTests {
    /// The sidebar asks for the Campfire queue whenever it redraws, so it must stay cheap with
    /// every card collected.
    @MainActor @Test func reviewQueueIsCheapWithEverythingCleared() throws {
        let library = try ContentLibrary.loadBundled()
        let model = GameModel(store: .temporary(), legs: library.legs)
        let score = StarScore(passed: true, hintsUsed: 0, solutionShown: false, checkAttempts: 1, par: 2)
        for level in library.legs.flatMap(\.levels) { _ = model.recordClear(level: level, score: score) }
        #expect(model.reviewCards.count == library.reviewCards.count)
        let clock = ContinuousClock()
        let elapsed = clock.measure { for _ in 0..<100 { _ = model.reviewQueue().count } }
        #expect(elapsed < .seconds(1), "100 queue builds took \(elapsed)")
    }

    @Test func contentLoadsQuickly() throws {
        let clock = ContinuousClock()
        let elapsed = try clock.measure { _ = try ContentLibrary.loadBundled() }
        #expect(elapsed < .seconds(2), "loading took \(elapsed)")
    }
}
