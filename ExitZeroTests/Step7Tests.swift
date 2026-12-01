import Foundation
import Testing
@testable import ExitZero

@Suite("Garage goals")
@MainActor
struct GarageGoalTests {
    @Test func goalsLatchOnceReached() {
        let goals = [GarageGoal(text: "a", when: [GarageCondition(reading: "stages", min: 3)]),
                     GarageGoal(text: "b", when: [GarageCondition(reading: "matches_target", equals: 1)])]
        var tracker = GarageGoalTracker(goals: goals)
        #expect(tracker.update(["stages": 2]).isEmpty)
        #expect(tracker.update(["stages": 3, "matches_target": 0]) == [0])
        #expect(tracker.update(["stages": 1, "matches_target": 1]) == [1])   // goal 0 stays reached
        #expect(tracker.allReached)
    }

    @Test func everyGarageLevelUsesRealReadings() throws {
        let library = try ContentLibrary.loadBundled()
        let garages = library.levels.filter { $0.type == .garage }
        #expect(!garages.isEmpty)
        for level in garages {
            let spec = try #require(level.garage)
            for goal in spec.goals {
                for condition in goal.when { #expect(spec.tool.readings[condition.reading] != nil, "\(level.id)") }
            }
        }
    }

    @Test func pipelineOutputIsReadStageByStage() {
        let stdout = "\u{1E}OUT 0\u{1E}a\nb\n\u{1E}ERR 0\u{1E}\u{1E}OUT 1\u{1E}2\n\u{1E}ERR 1\u{1E}oops\n\u{1E}END\u{1E}"
        let outputs = PipelineGarageModel.parse(stdout, count: 2)
        #expect(outputs.map(\.stdout) == ["a\nb\n", "2\n"])
        #expect(outputs.map(\.stderr) == ["", "oops\n"])
        #expect(outputs.map(\.lines) == [2, 1])
    }

    @Test func replayScriptsDecodeEachCommand() {
        let script = TerminalSession.replayScript(["echo 'a b'", "cd \"2019\""])
        #expect(script.components(separatedBy: "\n").filter { !$0.isEmpty }.count == 2)
        #expect(script.contains(Data("cd \"2019\"".utf8).base64EncodedString()))
    }
}

/// Live shells and real pipelines (in the serialized engine suite).
extension ShellEngineTests {
    @MainActor private func waitUntil(_ condition: () -> Bool, seconds: Double = 15) async throws {
        let deadline = Date.now.addingTimeInterval(seconds)
        while !condition() {
            guard Date.now < deadline else { Issue.record("timed out waiting"); return }
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    @MainActor @Test func theTerminalKeepsStateAndCanBeInterrupted() async throws {
        let terminal = TerminalSession(shell: .bash, commandLimit: 20, runnerURL: engine.runnerURL) {
            ShellJob(code: "")
        }
        terminal.start()
        try await waitUntil { terminal.state == .ready }
        for command in ["mkdir trips && cd trips", "x='a b'", "echo \"[$x]\"; pwd", "nosuchcmd", "echo status $?"] {
            terminal.input = command
            terminal.submit()
            try await waitUntil { terminal.state == .ready }
        }
        let output = terminal.entries.filter { $0.kind == .output }.map(\.text).joined()
        #expect(output.contains("[a b]"))
        #expect(output.contains("/work/trips"))
        #expect(output.contains("status 127"))
        #expect(terminal.entries.contains { $0.kind == .error && $0.text.contains("nosuchcmd") })
        #expect(terminal.promptFolder == "glovebox/trips")
        #expect(terminal.history.map(\.status) == [0, 0, 0, 127, 0])

        terminal.input = "sleep 30"
        terminal.submit()
        try await Task.sleep(for: .milliseconds(500))
        terminal.interrupt()
        try await waitUntil({ terminal.state == .ready }, seconds: 5)
        #expect(terminal.history.last?.status == 130)
        #expect(terminal.history.last?.interrupted == true)
        #expect(terminal.completedCommands.count == 5)

        terminal.historyUp()
        #expect(terminal.input == "sleep 30")
        terminal.historyUp()
        #expect(terminal.input == "echo status $?")
        terminal.historyDown(); terminal.historyDown()
        #expect(terminal.input == "")
        terminal.stop()
    }

    @MainActor @Test func aTerminalLevelIsCheckedByReplayingTheCommands() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "cubby-hollow.at-the-prompt"))
        let session = model.session(for: level)
        let terminal = try #require(session.terminal)
        terminal.start()
        try await waitUntil { terminal.state == .ready }
        for command in level.solutionCode.split(separator: "\n").map(String.init) {
            terminal.input = command
            terminal.submit()
            try await waitUntil { terminal.state == .ready }
        }
        session.check()
        await session.waitForRun()
        let failures = session.checks.filter { !$0.passed }
        #expect(failures.isEmpty, "\(failures)")
        #expect(session.completion != nil)
        terminal.stop()
    }

    @MainActor @Test func thePipelineGarageRunsRealCommands() async throws {
        let glovebox = try #require(Bundle.main.url(forResource: "glovebox", withExtension: nil, subdirectory: "Content"))
        let model = PipelineGarageModel(
            settings: GarageSettings(stages: ["cat receipts/fuel-2019.csv", "tail -n +2", "cut -d, -f2", "sort", "uniq -c", "sort -rn"],
                                     target: "tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq -c | sort -rn"),
            engine: engine, files: glovebox)
        await model.run()
        #expect(model.outputs.count == 6)
        #expect(model.outputs[0].stdout.hasPrefix("date,town"))
        #expect(model.outputs[2].stdout.hasPrefix("Kanab\n"))
        #expect(model.readings["matches_target"] == 1)
        #expect(model.readings["errors"] == 0)
        model.stages.append("nosuchcommand")
        #expect(model.readings["matches_target"] == 0)   // stale until run again
        await model.run()
        #expect(model.readings["errors"] == 1)
    }

    @MainActor @Test func askingBashConfirmsTheEngine() async throws {
        let model = ExpansionEngineModel(settings: GarageSettings(line: "echo {a,b} \"$trip\"", variables: ["trip": "Big Sur"]),
                                         engine: engine)
        await model.askBash()
        #expect(model.bashArgs == ["echo", "a", "b", "Big Sur"])
        #expect(model.readings["bash_agrees"] == 1)
        #expect(model.readings["args"] == 3)
    }
}
