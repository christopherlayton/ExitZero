import Foundation
import Testing
@testable import ExitZero

@Suite("Shell colouring")
struct ShellSyntaxTests {
    private func kinds(_ code: String) -> [(String, ShellSyntax.Kind)] {
        let ns = code as NSString
        return ShellSyntax.tokens(in: code).map { (ns.substring(with: $0.range), $0.kind) }
    }

    @Test func colouresTheUsualPieces() {
        let found = kinds("#!/usr/bin/env bash\n# note\nname=\"Mags $USER\"\nif [ -f x ]; then echo 'hi' | wc -l > out.txt 2>&1; fi\n")
        let byText = Dictionary(found.map { ($0.0, $0.1) }, uniquingKeysWith: { a, _ in a })
        #expect(byText["#!/usr/bin/env bash"] == .comment)
        #expect(byText["# note"] == .comment)
        #expect(byText["$USER"] == .variable)
        #expect(byText["if"] == .keyword)
        #expect(byText["then"] == .keyword)
        #expect(byText["fi"] == .keyword)
        #expect(byText["echo"] == .builtin)
        #expect(byText["'hi'"] == .string)
        #expect(byText["|"] == .operator)
        #expect(byText[">"] == .operator)
        #expect(byText["2>&1"] == .operator)
        #expect(byText[";"] == .operator)
    }

    @Test func aHashInsideAWordIsNotAComment() {
        let found = kinds("echo ${#name} file#2")
        #expect(!found.contains { $0.1 == .comment })
        #expect(found.contains { $0.0 == "${#name}" && $0.1 == .variable })
    }

    @Test func wordsAreOnlyKeywordsWhereCommandsGo() {
        let found = kinds("echo if done")
        #expect(found.filter { $0.1 == .keyword }.isEmpty)
    }
}

@Suite("Error tips")
struct ErrorExplainerTests {
    // Real messages, collected from the three shells through the sandbox on 2026-11-30.
    @Test(arguments: [
        ("script.sh: line 1: nosuch: command not found", ShellKind.bash, "`nosuch`"),
        ("script.zsh:1: command not found: nosuch", .zsh, "`nosuch`"),
        ("cat: missing.txt: No such file or directory", .bash, "doesn't exist"),
        ("script.sh: line 1: [: =: unary operator expected", .bash, "Quote it"),
        ("script.sh: line 1: [: missing `]'", .bash, "`]`"),
        ("script.zsh:[:1: ']' expected", .zsh, "`]`"),
        ("script.sh: line 1: [: abc: integer expected", .bash, "whole numbers"),
        ("script.sh: line 1: [: abc: integer expression expected", .bash3, "whole numbers"),
        ("script.sh: line 1: [: too many arguments", .bash, "Quote"),
        ("script.sh: line 1: ./f: Permission denied", .bash, "chmod +x"),
        ("script.sh: line 1: ${x^^}: bad substitution", .bash3, "Bash 3.2"),
        ("script.sh: line 1: nope: unbound variable", .bash, "set -u"),
        ("script.zsh:1: no matches found: *.nothing", .zsh, "zsh"),
        ("script.zsh:1: parse error near `done'", .zsh, "zsh"),
        ("script.sh: line 1: syntax error near unexpected token `)'", .bash, "`)`"),
        ("script.sh: line 2: syntax error: unexpected end of file from `if' command on line 1", .bash, "`fi`"),
        ("script.sh: line 1: unexpected EOF while looking for matching `\"'", .bash, "quote"),
        ("script.sh: line 1: cd: f: Not a directory", .bash, "a file"),
    ])
    func knownErrorsGetATip(message: String, shell: ShellKind, mentions: String) throws {
        let tip = try #require(ErrorExplainer.explain(message, shell: shell))
        #expect(tip.contains(mentions), "\(tip)")
    }

    @Test func otherLinesGetNoTip() {
        #expect(ErrorExplainer.explain("hello from stderr", shell: .bash) == nil)
    }
}

@Suite("Files tab")
struct FileChangeTests {
    private func entry(_ path: String, _ type: ShellRunResult.TreeEntry.Kind = .file, hash: String? = "a",
                       mode: String = "644") -> ShellRunResult.TreeEntry {
        let json = """
            {"path": \(String(reflecting: path)), "type": "\(type.rawValue)", "size": 1, "mode": "\(mode)",
             "hash": \(hash.map { "\"\($0)\"" } ?? "null"), "target": null}
            """
        return try! JSONDecoder().decode(ShellRunResult.TreeEntry.self, from: Data(json.utf8))
    }

    @Test func marksNewChangedDeletedAndUnchanged() {
        let before = [entry("a", .dir, hash: nil), entry("a/b.txt"), entry("gone.txt"), entry("same.txt"), entry("mode.sh")]
        let after = [entry("a", .dir, hash: nil), entry("a/b.txt", hash: "b"), entry("same.txt"), entry("new.txt"),
                     entry("mode.sh", mode: "755")]
        let changes = FileChange.compare(before: before, after: after)
        let status = Dictionary(changes.map { ($0.path, $0.status) }, uniquingKeysWith: { a, _ in a })
        #expect(status == ["a": .unchanged, "a/b.txt": .changed, "gone.txt": .deleted, "same.txt": .unchanged,
                           "new.txt": .new, "mode.sh": .changed])
        #expect(changes.map(\.path) == ["a", "a/b.txt", "gone.txt", "mode.sh", "new.txt", "same.txt"])
        #expect(changes.first { $0.path == "a/b.txt" }?.depth == 1)
        #expect(FileChange.changesWithFolders(changes).map(\.path) == ["a", "a/b.txt", "gone.txt", "mode.sh", "new.txt"])
    }
}

/// Playing levels through the real engine (in the serialized engine suite).
extension ShellEngineTests {
    @MainActor @Test func aScriptLevelIsPlayedRunThenCheckToThreeStars() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "driveway.whats-on-the-drive"))
        let session = model.session(for: level)
        session.code = level.solutionCode
        session.run()
        await session.waitForRun()
        #expect(session.result?.exitCode == 0)
        #expect(session.result?.stdout.contains("README.txt") == true)
        #expect(session.result?.files["README.txt"]?.hasPrefix("GLOVEBOX DRIVE") == true)
        #expect(session.outputTab == .terminal)
        #expect(session.checkAttempts == 0)   // Run is free

        session.check()
        await session.waitForRun()
        #expect(session.outputTab == .checks)
        let allPassed = session.checks.allSatisfy { $0.passed }
        #expect(allPassed)
        #expect(session.completion?.score.stars == 3)
        #expect(model.bestStars(level.id) == 3)
    }

    @MainActor @Test func aFailingCheckCostsAnAttemptAndShowsWhy() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "driveway.whats-on-the-drive"))
        let session = model.session(for: level)
        session.code = "#!/usr/bin/env bash\necho nothing here\n"
        session.check()
        await session.waitForRun()
        #expect(session.checkAttempts == 1)
        #expect(session.completion == nil)
        #expect(session.checks.contains { !$0.passed && $0.message != nil })
    }

    @MainActor @Test func traceIsRecordedWhenSwitchedOn() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "driveway.whats-on-the-drive"))
        let session = model.session(for: level)
        session.code = "x=1\necho \"$x\""
        session.traceOn = true
        session.run()
        await session.waitForRun()
        #expect(session.result?.trace == ["+ x=1", "+ echo 1"])
    }

    @MainActor @Test func aPredictAnswerShowsWhatTheShellPrinted() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "driveway.echo-echo"))
        let session = model.session(for: level)
        session.select(1)
        session.lockInAnswer()
        await session.waitForQuizRun()
        #expect(session.quizOutputs[0]?.stdout == "Hello, driveway\n")
        #expect(session.quiz.currentSolved)
    }
}
