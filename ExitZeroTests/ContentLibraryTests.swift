import Foundation
import Testing
@testable import ExitZero

@Suite("Content")
struct ContentLibraryTests {
    let library: ContentLibrary

    init() throws { library = try ContentLibrary.loadBundled() }

    @Test func everyLegLoadsInOrderWithItsStory() {
        #expect(library.legs.map(\.id) == Array(0...14))
        #expect(library.legs.allSatisfy { !$0.briefing.isEmpty })
        for leg in library.legs where !leg.levels.isEmpty {
            #expect(leg.postcard != nil, "\(leg.name) has levels but no postcard")
        }
    }

    @Test func legsZeroToTwoHaveTheirLevels() throws {
        #expect(library.legs.prefix(14).map(\.levels.count) == [7, 11, 13, 11, 10, 10, 9, 9, 11, 9, 8, 8, 9, 9])
        let laterLegsEmpty = library.legs.dropFirst(14).allSatisfy { $0.levels.isEmpty }
        #expect(laterLegsEmpty)
        let driveway = try #require(library.legs.first)
        #expect(driveway.levels.prefix(3).map(\.type) == [.briefing, .script, .predict])
        let script = driveway.levels[1]
        #expect(script.filesFolder?.lastPathComponent == "glovebox")   // "files": "glovebox"
        #expect(!script.checkCode.isEmpty)
        #expect(driveway.levels[2].par == 3)   // quiz par defaults to one answer per question
        #expect(library.reviewCards.count == 112 + 101)   // 112 quiz questions plus 101 review.json cards
        let postcards = library.legs.prefix(14).allSatisfy { $0.postcard != nil }
        #expect(postcards)
    }

    @Test func gloveboxCopiesMatchTheDrive() throws {
        let fm = FileManager.default
        let drive = try #require(Bundle.main.url(forResource: "glovebox", withExtension: nil, subdirectory: "Content"))
        for level in library.levels where level.usesGlovebox {
            let files = try #require(level.filesFolder)
            let enumerator = try #require(fm.enumerator(at: files, includingPropertiesForKeys: [.isRegularFileKey]))
            var count = 0
            for case let url as URL in enumerator where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
                let rel = String(url.standardizedFileURL.path.dropFirst(files.standardizedFileURL.path.count + 1))
                #expect(try Data(contentsOf: url) == Data(contentsOf: drive.appending(path: rel)), "\(level.id): \(rel)")
                count += 1
            }
            #expect(count > 0)
        }
    }

    @Test func dataBankCopiesMatchTheBank() throws {
        let bank = try #require(Bundle.main.url(forResource: "data-bank", withExtension: nil, subdirectory: "Content"))
        let users = library.levels.filter { !$0.dataBankFiles.isEmpty }
        #expect(!users.isEmpty)
        for level in users {
            let files = try #require(level.filesFolder)
            for name in level.dataBankFiles {
                #expect(try Data(contentsOf: files.appending(path: name)) == Data(contentsOf: bank.appending(path: name)),
                        "\(level.id): \(name)")
            }
        }
    }

    @Test func badContentIsRejectedWithAReason() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appending(path: "ez-content-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: root) }
        let leg = root.appending(path: "leg-00-test")
        let level = leg.appending(path: "01-quiz")
        try fm.createDirectory(at: level, withIntermediateDirectories: true)
        try #"{"id": 0, "name": "Test", "skills": "", "concepts": "", "map_position": {"x": 0, "y": 0}, "briefing": "b", "postcard": {"title": "t", "place": "p", "text": "x"}}"#
            .write(to: leg.appending(path: "leg.json"), atomically: true, encoding: .utf8)
        try "# Quiz".write(to: level.appending(path: "lesson.md"), atomically: true, encoding: .utf8)
        try #"{"id": "t.quiz", "title": "Q", "type": "briefing", "miles": 10, "quiz": [{"prompt": "?", "choices": ["a", "b"], "answer": 2}]}"#
            .write(to: level.appending(path: "level.json"), atomically: true, encoding: .utf8)
        #expect(throws: ContentError.self) { try ContentLibrary.load(from: root) }

        try #"{"id": "t.quiz", "title": "Q", "type": "briefing", "miles": 10, "quiz": [{"prompt": "?", "choices": ["a", "b"], "answer": 1}], "unlocks": ["nowhere"]}"#
            .write(to: level.appending(path: "level.json"), atomically: true, encoding: .utf8)
        #expect(throws: ContentError.self) { try ContentLibrary.load(from: root) }
    }
}

/// Plays the bundled levels through the real engine, as the validator does (part of the
/// serialized engine suite, so they never run beside the fork-bomb test).
extension ShellEngineTests {
    @Test func everySolutionPassesAndNoStarterDoes() async throws {
        let library = try ContentLibrary.loadBundled()
        for level in library.levels where !level.type.isQuiz {
            let solved = try await engine.run(level.job(code: level.solutionCode))
            #expect(solved.passed, "\(level.id): \(solved.checks.filter { !$0.passed })")
            let started = try await engine.run(level.job(code: level.starterCode))
            #expect(!started.passed, "\(level.id): the starter passes")
            #expect(!started.checks.contains { $0.internal == true }, "\(level.id)")
        }
    }

    @Test func everyPredictAnswerMatchesTheRealShell() async throws {
        let library = try ContentLibrary.loadBundled()
        for level in library.levels where level.type == .predict {
            for (n, question) in (level.quiz ?? []).enumerated() where question.runsCode && question.matchOutput != false {
                let code = try #require(question.code)
                let result = try await engine.run(level.job(code: code, check: false))
                let printed = result.stdout.hasSuffix("\n") ? String(result.stdout.dropLast()) : result.stdout
                #expect(printed == question.choices[question.answer], "\(level.id) question \(n + 1)")
            }
        }
    }
}
