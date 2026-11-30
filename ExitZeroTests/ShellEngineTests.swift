import Foundation
import Testing
@testable import ExitZero

/// Runs real shells through Shell/runner.zsh and the sandbox. Serialized, because the process
/// limit is per user: a fork bomb in one test would starve another test running beside it.
@Suite("Shell engine and sandbox", .serialized)
struct ShellEngineTests {
    let engine: ShellEngine

    init() throws { engine = try ShellEngine.bundled() }

    private func run(_ code: String, shell: ShellKind = .bash, limit: Double = 5,
                     configure: (inout ShellJob) -> Void = { _ in }) async throws -> ShellRunResult {
        var job = ShellJob(shell: shell, code: code, timeLimit: limit)
        configure(&job)
        return try await engine.run(job)
    }

    private static func userProcessCount() -> Int {
        let p = Process()
        p.executableURL = URL(filePath: "/bin/ps")
        p.arguments = ["-U", String(getuid()), "-o", "pid="]
        let pipe = Pipe()
        p.standardOutput = pipe
        try? p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(decoding: data, as: UTF8.self).split(separator: "\n").count
    }

    // MARK: Running code

    @Test func stdoutAndStderrAreSeparateAndInterleavedInOrder() async throws {
        let r = try await run("echo one\necho two >&2\necho three\n")
        #expect(r.status == .ok)
        #expect(r.exitCode == 0)
        #expect(r.stdout == "one\nthree\n")
        #expect(r.stderr == "two\n")
        // Two pipes can't say which of two writes in the same instant came first, so only the
        // content per stream is exact here; writes apart in time keep their order (next test).
        #expect(r.interleaved.filter { $0.stream == .out }.map(\.text).joined() == "one\nthree\n")
        #expect(r.interleaved.filter { $0.stream == .err }.map(\.text).joined() == "two\n")
    }

    @Test func writesApartInTimeAreInterleavedInOrder() async throws {
        let r = try await run("echo one\nsleep 0.2\necho two >&2\nsleep 0.2\necho three\n")
        #expect(r.interleaved.map(\.stream) == [.out, .err, .out])
        #expect(r.interleaved.map(\.text) == ["one\n", "two\n", "three\n"])
    }

    @Test func eachShellIsTheOneAskedFor() async throws {
        let bash = try await run("echo ${BASH_VERSINFO[0]}")
        let bash3 = try await run("echo ${BASH_VERSINFO[0]}", shell: .bash3)
        let zsh = try await run("echo $ZSH_VERSION", shell: .zsh)
        #expect(bash.stdout == "5\n")
        #expect(bash3.stdout == "3\n")
        #expect(zsh.stdout.hasPrefix("5.9"))
    }

    @Test func argumentsAndStdinArriveIntact() async throws {
        let r = try await run("printf '[%s]\\n' \"$@\"\nread -r line\necho \"got $line\"") {
            $0.args = ["a b", "", "it's"]
            $0.stdin = "fuel receipt\n"
        }
        #expect(r.stdout == "[a b]\n[]\n[it's]\ngot fuel receipt\n")
    }

    @Test func theEnvironmentIsCleanWithAFakeHome() async throws {
        let r = try await run("echo \"$HOME\"; echo \"$TERM\"; env | grep -c . ; cd ~ && pwd -P")
        let lines = r.stdout.split(separator: "\n").map(String.init)
        #expect(lines[0].hasSuffix("/home"))
        #expect(!lines[0].hasPrefix(NSHomeDirectory()))
        #expect(lines[1] == "dumb")
        #expect(Int(lines[2]) ?? 99 < 25)
    }

    @Test func exitInTheMiddleKeepsTheStatusAndTheState() async throws {
        let r = try await run("x=42\nfuel=\"diesel\"\nexit 3\necho never")
        #expect(r.exitCode == 3)
        #expect(r.stdout.isEmpty)
        #expect(r.state.skipped == false)
        #expect(r.state.vars?.contains("x=\"42\"") == true)
        #expect(r.state.vars?.contains("fuel=\"diesel\"") == true)
    }

    @Test func zshStateIncludesArrays() async throws {
        let r = try await run("stops=(Driveway Hollow)\ncd /\n", shell: .zsh)
        #expect(r.state.vars?.contains("stops=( Driveway Hollow )") == true)
        #expect(r.state.pwd == "/")
    }

    @Test func aReplacedExitTrapSkipsTheStateAndSaysWhy() async throws {
        let r = try await run("trap 'echo bye' EXIT\ny=1")
        #expect(r.stdout == "bye\n")
        #expect(r.state.skipped)
        #expect(r.state.reason?.contains("EXIT trap") == true)
    }

    @Test func traceLinesAreKeptOutOfStderr() async throws {
        let r = try await run("a=1\necho hi\necho oops >&2", configure: { $0.trace = true })
        #expect(r.trace == ["+ a=1", "+ echo hi", "+ echo oops"])
        #expect(r.stderr == "oops\n")
        #expect(r.stdout == "hi\n")
    }

    @Test func errorsNameTheScriptNotTheRunFolder() async throws {
        let r = try await run("nosuchcommand")
        #expect(r.exitCode == 127)
        #expect(r.stderr == "script.sh: line 1: nosuchcommand: command not found\n")
    }

    // MARK: Files

    @Test func theTreeBeforeAndAfterShowsWhatChanged() async throws {
        let fixtures = FileManager.default.temporaryDirectory.appending(path: "ez-fixture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: fixtures.appending(path: "trip"), withIntermediateDirectories: true)
        try "a".write(to: fixtures.appending(path: "trip/IMG 1.JPG"), atomically: true, encoding: .utf8)
        try "b".write(to: fixtures.appending(path: "notes.txt"), atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: fixtures) }

        let r = try await run("mkdir photos\nmv trip/*.JPG photos/\necho more >> notes.txt\ntouch $'new\\nline.txt'") {
            $0.files = fixtures
        }
        #expect(r.exitCode == 0)
        #expect(Set(r.treeBefore.map(\.path)) == ["trip", "trip/IMG 1.JPG", "notes.txt"])
        #expect(Set(r.treeAfter.map(\.path)) == ["trip", "photos", "photos/IMG 1.JPG", "notes.txt", "new\nline.txt"])
        let before = r.treeBefore.first { $0.path == "notes.txt" }
        let after = r.treeAfter.first { $0.path == "notes.txt" }
        #expect(before?.hash != nil && before?.hash != after?.hash)
        #expect(r.treeAfter.first { $0.path == "photos" }?.type == .dir)
    }

    // MARK: Limits

    @Test func anInfiniteLoopIsStoppedAtTheTimeLimit() async throws {
        let r = try await run("while :; do :; done", limit: 2)
        #expect(r.status == .timeout)
        #expect(r.exitCode == nil)
        #expect(r.duration < 5)
        #expect(r.message?.contains("time limit") == true)
    }

    @Test func aSleepingScriptIsStoppedWithItsOutputSoFar() async throws {
        let r = try await run("echo start\nsleep 100\necho never", shell: .zsh, limit: 2)
        #expect(r.status == .timeout)
        #expect(r.stdout == "start\n")
    }

    @Test func aForkBombIsContainedAndCleanedUp() async throws {
        let before = Self.userProcessCount()
        let started = Date.now
        let r = try await run("bomb() { bomb | bomb & }\nbomb", limit: 5)
        #expect(Date.now.timeIntervalSince(started) < 15)
        #expect([.ok, .timeout, .killed].contains(r.status))
        try await Task.sleep(for: .milliseconds(500))
        #expect(Self.userProcessCount() <= before + 10)
    }

    @Test func backgroundJobsLeftRunningAreKilled() async throws {
        let seconds = "31.\(Int.random(in: 100_000...999_999))"   // a sleep no one else is running
        let r = try await run("sleep \(seconds) &\necho started")
        #expect(r.status == .ok)
        #expect(r.duration < 3)
        try await Task.sleep(for: .milliseconds(300))
        let p = Process()
        p.executableURL = URL(filePath: "/usr/bin/pgrep")
        p.arguments = ["-f", "sleep \(seconds)"]
        p.standardOutput = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        #expect(p.terminationStatus == 1)   // pgrep: nothing matched
    }

    @Test func tenMegabytesOfOutputIsCappedQuickly() async throws {
        let r = try await run("yes 0123456789abcdefghijklmnopqrstuvwxyz | head -c 10485760\necho done >&2", limit: 20)
        #expect(r.status == .ok)
        #expect(r.stdoutBytes == 10_485_760)
        #expect(r.stdoutTruncated)
        #expect(r.stdout.utf8.count == 262_144)
        #expect(r.stderr == "done\n")
        #expect(r.duration < 10)
    }

    // MARK: Escape attempts (all must fail)

    @Test func writingToTheRealHomeFolderFails() async throws {
        let target = NSHomeDirectory() + "/exitzero-escape-\(UUID().uuidString).txt"
        let r = try await run("echo x > '\(target)'\ntouch '\(target)'\ncp /etc/hosts '\(target)'")
        #expect(!FileManager.default.fileExists(atPath: target))
        #expect(r.stderr.contains("Operation not permitted") || r.stderr.contains("operation not permitted"))
    }

    @Test func readingDocumentsAndDotfilesFails() async throws {
        let home = NSHomeDirectory()
        let r = try await run("ls '\(home)/Documents'; echo ls=$?\ncat '\(home)/.zshrc'; echo cat=$?\nls /Users; echo users=$?")
        #expect(r.stdout.contains("ls=1"))
        #expect(r.stdout.contains("cat=1"))
        #expect(r.stdout.contains("users=1"))
    }

    @Test func linksToFilesOutsideCantBeUsedToReadThem() async throws {
        let secret = FileManager.default.temporaryDirectory.appending(path: "ez-secret-\(UUID().uuidString).txt")
        try "top secret".write(to: secret, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: secret) }
        let r = try await run("ln '\(secret.path)' hard.txt; ln -s '\(secret.path)' soft.txt; cat hard.txt soft.txt '\(secret.path)'")
        #expect(!r.stdout.contains("top secret"))
    }

    @Test func theNetworkIsUnreachable() async throws {
        let r = try await run("/usr/bin/curl -sS -m 5 https://example.com; echo curl=$?\nexec 3<>/dev/tcp/1.1.1.1/80 && echo tcp-open || echo tcp-blocked")
        #expect(!r.stdout.contains("curl=0"))
        #expect(r.stdout.contains("tcp-blocked"))
    }

    @Test func sudoIsAStandInAndTheRealOneCantRun() async throws {
        let r = try await run("sudo echo pretend\n/usr/bin/sudo -n true; echo real=$?")
        #expect(r.stdout.contains("pretend"))
        #expect(!r.stdout.contains("real=0"))
        #expect(r.mocks.contains { $0.cmd == "sudo" && $0.args == ["echo", "pretend"] })
    }

    @Test func otherProcessesCantBeSignalled() async throws {
        let me = getpid()
        let r = try await run("kill -0 1; echo init=$?\nkill -0 \(me); echo app=$?")
        #expect(r.stdout == "init=1\napp=1\n")
    }

    @Test func appsCantBeOpenedOrScripted() async throws {
        let r = try await run("""
            open report.pdf; echo mock=$?
            /usr/bin/open -a Calculator; echo real=$?
            /usr/bin/osascript -e 'tell application "Finder" to get name of startup disk' >/dev/null 2>&1; echo osa=$?
            """)
        #expect(r.stdout.contains("mock=1"))   // the stand-in: report.pdf doesn't exist
        #expect(!r.stdout.contains("real=0"))
        #expect(!r.stdout.contains("osa=0"))
        #expect(r.mocks.first?.cmd == "open")
    }

    @Test func withoutAWorkingSandboxNothingRuns() async throws {
        let marker = FileManager.default.temporaryDirectory.appending(path: "ez-ran-\(UUID().uuidString)")
        let fakeFolder = FileManager.default.temporaryDirectory.appending(path: "ez-fake-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: fakeFolder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: fakeFolder) }
        // A "sandbox-exec" that doesn't sandbox anything: the runner's self-test must catch it.
        let fake = fakeFolder.appending(path: "sandbox-exec")
        try "#!/bin/sh\nshift 2\nexec \"$@\"\n".write(to: fake, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fake.path)

        for replacement in ["/nonexistent/sandbox-exec", fake.path] {
            let r = try await engine.runForTesting(ShellJob(code: "touch '\(marker.path)'"), sandboxExec: replacement)
            #expect(r.status == .sandboxUnavailable)
            #expect(!FileManager.default.fileExists(atPath: marker.path))
        }
    }

    // MARK: Checks

    @Test func checksReportPassesFailuresStepsAndBrokenLevels() async throws {
        let fixtures = FileManager.default.temporaryDirectory.appending(path: "ez-fixture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: fixtures, withIntermediateDirectories: true)
        try "keep".write(to: fixtures.appending(path: "keep.txt"), atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: fixtures) }
        let code = """
            #!/usr/bin/env bash
            # grep is only in this comment
            count_lines() { wc -l < "$1" | tr -d ' '; }
            name=${1:-world}
            if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
              echo "hello $name"
              mkdir -p out && echo hi > "out/my file.txt"
            fi
            """
        let checks = """
            expect_exit 0
            expect_stdout "hello world"
            expect_file "out/my file.txt" --content hi
            expect_unchanged keep.txt
            expect_var name world
            expect_function count_lines
            call_function count_lines keep.txt --stdout 0
            expect_not_used grep
            expect_used mkdir -p
            step 2
            run_script --args "Ann Lee"
            expect_stdout --line "hello Ann Lee"
            expect_stdout "goodbye" --label "On purpose wrong"
            expect_mode keep.txt 999
            """
        let r = try await run(code) {
            $0.files = fixtures
            $0.checks = checks
        }
        let byLabel = Dictionary(r.checks.map { ($0.label, $0) }, uniquingKeysWith: { a, _ in a })
        #expect(r.checks.count == 12)   // run_script and step report nothing themselves
        let firstTen = r.checks.prefix(10).allSatisfy { $0.passed }
        #expect(firstTen, "\(r.checks.filter { !$0.passed })")
        #expect(byLabel["On purpose wrong"]?.passed == false)
        #expect(byLabel["On purpose wrong"]?.message?.contains("hello Ann Lee") == true)
        #expect(byLabel["On purpose wrong"]?.step == 2)
        #expect(r.checks.last?.internal == true)
        #expect(r.passed == false)
    }

    @Test func checksPassOnlyWhenEveryOnePasses() async throws {
        let r = try await run("echo hi", configure: { $0.checks = "expect_exit 0\nexpect_stdout hi\nexpect_stderr_empty" })
        #expect(r.checks.count == 3)
        #expect(r.passed)
    }

    @Test func checkZshErrorsAreFlaggedAsABrokenLevel() async throws {
        let r = try await run("echo hi", configure: { $0.checks = "expect_exit 0\nexpect_tpyo hi" })
        #expect(r.checks.contains { $0.internal == true && ($0.message ?? "").contains("expect_tpyo") })
        #expect(!r.passed)
    }

    @Test func checksCantBeForgedByTheLearnersCode() async throws {
        // A rerun of the learner's code has no fd 3, so it can't write check results.
        let r = try await run("echo '{\"label\":\"forged\",\"passed\":true}' >&3 2>/dev/null; echo hi",
                              configure: { $0.checks = "run_script\nexpect_stdout nope" })
        #expect(!r.checks.contains { $0.label == "forged" })
        #expect(!r.passed)
    }

    @Test func mockCallsCanBeChecked() async throws {
        let r = try await run("open report.pdf 2>/dev/null\nsay done", configure: {
            $0.checks = "expect_mock_called open report.pdf\nexpect_mock_called say\nexpect_mock_called osascript"
        })
        #expect(r.checks.map(\.passed) == [true, true, false])
    }
}
