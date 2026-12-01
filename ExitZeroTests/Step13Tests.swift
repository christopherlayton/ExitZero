import Foundation
import Testing
@testable import ExitZero

@Suite("Garage tools, round 3 (models)")
struct GarageTools3ModelTests {
    static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// Tuesday 1 December 2026, 10:00 UTC.
    static let start = utc.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 10))!

    func runs(_ line: String, _ count: Int, format: String) throws -> [String] {
        let schedule = try CronSchedule.parse(line).get()
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = Self.utc.timeZone
        f.dateFormat = format
        return schedule.runs(after: Self.start, limit: count, calendar: Self.utc).map { f.string(from: $0) }
    }

    @Test func cronFindsTheNextRuns() throws {
        // Expected values worked out separately, minute by minute.
        #expect(try runs("0 9 * * 1-5", 6, format: "EEE dd HH:mm")
                == ["Wed 02 09:00", "Thu 03 09:00", "Fri 04 09:00", "Mon 07 09:00", "Tue 08 09:00", "Wed 09 09:00"])
        // Both day fields restricted: the 13th OR a Friday.
        #expect(try runs("0 0 13 * 5", 5, format: "EEE dd MMM") == ["Fri 04 Dec", "Fri 11 Dec", "Sun 13 Dec", "Fri 18 Dec", "Fri 25 Dec"])
        #expect(try runs("0 0 29 2 *", 2, format: "yyyy-MM-dd") == ["2028-02-29", "2032-02-29"])
        #expect(try runs("*/20 10 * * *", 3, format: "HH:mm") == ["10:20", "10:40", "10:00"])
        #expect(try runs("@daily", 1, format: "dd HH:mm") == ["02 00:00"])
        #expect(try runs("0 18 * * sat,SUN", 2, format: "EEE") == ["Sat", "Sun"])
        #expect(try runs("0 12 * * 7", 1, format: "EEE") == ["Sun"])   // 7 is Sunday too
    }

    @Test func cronRejectsBadLines() {
        for bad in ["* * * *", "60 * * * *", "* 24 * * *", "5/10 * * * *", "* * 0 * *", "*/0 * * * *", "10-5 * * * *", "@reboot", "x * * * *"] {
            if case .success = CronSchedule.parse(bad) { Issue.record("\(bad) should be rejected") }
        }
    }

    @Test func cronToLaunchd() throws {
        let morning = try CronSchedule.parse("30 7 * * *").get()
        #expect(morning.launchdEntryCount == 1)
        #expect(morning.launchdPlist == "<key>StartCalendarInterval</key>\n<dict>\n  <key>Hour</key>\n  <integer>7</integer>\n  <key>Minute</key>\n  <integer>30</integer>\n</dict>")
        let weekdays = try CronSchedule.parse("0 9 * * 1-5").get()
        #expect(weekdays.launchdEntryCount == 5)
        #expect(weekdays.launchdPlist?.hasPrefix("<key>StartCalendarInterval</key>\n<array>") == true)
        #expect(try CronSchedule.parse("* * * * *").get().launchdPlist == "<key>StartCalendarInterval</key>\n<dict/>")
        #expect(try CronSchedule.parse("*/5 * * * *").get().launchdEntryCount == 12)
        #expect(try CronSchedule.parse("*/5 */2 * * *").get().launchdPlist == nil)   // 144 dictionaries
        #expect(try CronSchedule.parse("0 0 13 * 5").get().dayOrWeekday)
    }

    @MainActor @Test func cronReadings() {
        let model = CronClockModel(settings: GarageSettings(line: "0 9 * * 1-5"), start: Self.start, calendar: Self.utc)
        #expect(model.readings["runs_per_week"] == 5)
        #expect(model.readings["weekdays"] == 5)
        #expect(model.readings["hour"] == 9)
        model.line = "*/15 * * * *"
        let perWeek = model.readings["runs_per_week"]
        #expect(perWeek == 672, "\(String(describing: perWeek))")
        #expect(model.readings["uses_step"] == 1)
        model.line = "nonsense"
        #expect(model.readings["valid"] == 0)
    }

    @Test func processTreeKeepsChangesInTheirOwnProcess() {
        var tree = ProcessTree()
        #expect(tree.outcome.printed.map(\.text) == ["trip=Maine", "trip=Utah"])
        #expect(tree.readings["change_lost"] == 1)
        tree.steps = [.init(op: .set("x", "1")), .init(op: .open(.pipe)), .init(op: .set("x", "2")), .init(op: .close), .init(op: .show("x"))]
        #expect(tree.outcome.printed.map(\.text) == ["x=1"])
        tree.shell = .zsh
        #expect(tree.outcome.printed.map(\.text) == ["x=2"])
        #expect(tree.readings["change_kept"] == 1)
        #expect(tree.readings["processes"] == 0)
    }

    @Test func pathFinderOrder() {
        var finder = PathFinder()
        #expect(finder.candidates == [.file("/opt/homebrew/bin/python3"), .file("/usr/bin/python3")])
        #expect(finder.readings["first_folder"] == 2)
        finder.folders.swapAt(1, 2)
        #expect(finder.candidates.first == .file("/usr/bin/python3"))
        finder.name = "echo"
        #expect(finder.candidates == [.builtin, .file("/usr/bin/echo"), .file("/bin/echo")])
        finder.name = "ll"
        #expect(finder.readings["kind"] == 1)
    }
}

/// The tools against the real shells, in the sandbox (part of the serialized engine suite).
extension ShellEngineTests {
    static let processTreeScenarios: [[ProcessTree.Op]] = [
        ProcessTree().steps.map(\.op),
        [.set("x", "1"), .set("y", "2"), .export("y"), .open(.child), .show("x"), .show("y"), .set("y", "3"), .close, .show("y")],
        [.set("x", "1"), .open(.pipe), .set("x", "2"), .show("x"), .close, .show("x")],
        [.set("x", "1"), .open(.background), .set("x", "5"), .show("x"), .close, .show("x")],
        [.export("a"), .set("a", "1"), .open(.subshell), .open(.child), .show("a"), .set("b", "2"), .open(.subshell), .show("b"),
         .close, .close, .show("b"), .close, .show("a")],
        [.open(.subshell), .set("x", "9"), .show("x")],
        [.export("z"), .open(.child), .show("z"), .close, .show("z")],
        [.export("z"), .set("z", "1"), .open(.child), .show("z"), .close],
        [.export("w"), .open(.subshell), .set("w", "2"), .open(.child), .show("w"), .close, .close],
        [.set("p", "1"), .open(.pipe), .export("p"), .set("q", "7"), .close, .open(.child), .show("p"), .show("q"), .close],
        [.set("n", "a"), .open(.child), .open(.pipe), .set("n", "b"), .close, .show("n"), .close],
    ]

    @Test func processTreeMatchesBashAndZsh() async throws {
        for shell in [ShellKind.bash, .zsh] {
            for ops in Self.processTreeScenarios {
                var tree = ProcessTree()
                tree.shell = shell
                tree.steps = ops.map { .init(op: $0) }
                let r = try await engine.run(ShellJob(shell: shell, code: tree.script, timeLimit: 5))
                let real = r.stdout.split(separator: "\n").map(String.init)
                #expect(real == tree.outcome.printed.map(\.text), "\(shell) \(ops)\nstderr: \(r.stderr)")
            }
        }
    }

    @Test func pathFinderBuiltinsAreBashBuiltins() async throws {
        let names = PathFinder.builtins.sorted()
        let script = names.map { "type -t '\($0)'" }.joined(separator: "\n") + "\n"
        let r = try await engine.run(ShellJob(code: script))
        #expect(r.stdout.split(separator: "\n").map(String.init) == Array(repeating: "builtin", count: names.count))
        let keywords = PathFinder.keywords.sorted()
        let k = try await engine.run(ShellJob(code: keywords.map { "type -t '\($0)'" }.joined(separator: "\n") + "\n"))
        #expect(k.stdout.split(separator: "\n").map(String.init) == Array(repeating: "keyword", count: keywords.count))
    }

    @Test func pathFinderMatchesTypeA() async throws {
        var finder = PathFinder()
        finder.functions = ["ls", "cdtrip"]
        finder.aliases = ["ll": "ls -l", "ls": "ls -G", "grep": "grep --color"]
        for (name, swap) in [("python3", false), ("python3", true), ("ls", false), ("echo", false), ("cd", false),
                             ("ll", false), ("grep", true), ("where.sh", false), ("cdtrip", false), ("nope", false),
                             ("if", false), ("type", false), ("zsh", true)] {
            var f = finder
            f.name = name
            if swap { f.folders.reverse() }
            let r = try await engine.run(ShellJob(code: f.bashScript, timeLimit: 5))
            #expect(PathFinder.parse(typeOutput: r.stdout, name: name) == f.candidates, "\(name) swap=\(swap)\n\(r.stdout)\n\(r.stderr)")
        }
    }
}
