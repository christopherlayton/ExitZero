import Foundation
import Testing
@testable import ExitZero

@Suite("Step 14: Long Hauls and the Scratch Camp")
struct Step14Tests {
    @MainActor @Test func stepsCountOnlyInOrder() {
        func r(_ step: Int, _ passed: Bool) -> CheckResult { CheckResult(label: "s\(step)", passed: passed, step: step) }
        #expect(LevelSession.stepsPassed([r(1, true), r(2, true), r(3, false)], stepCount: 3) == 2)
        #expect(LevelSession.stepsPassed([r(1, false), r(2, true), r(3, true)], stepCount: 3) == 0)
        #expect(LevelSession.stepsPassed([r(1, true), r(2, true), r(3, true)], stepCount: 3) == 3)
    }

    @Test func theLongHaulsHaveTheirSteps() throws {
        let library = try ContentLibrary.loadBundled()
        let hauls = library.legs.flatMap(\.levels).filter { $0.type == .longHaul }
        #expect(hauls.map(\.id) == ["the-coast.photo-renamer", "the-coast.whole-shebang"])
        #expect(hauls.map { $0.steps?.count ?? 0 } == [5, 6])
        let shebang = try #require(library.legs.first { $0.id == 13 })
        #expect(shebang.postcard?.title == "Postcard 14: The Whole Shebang")
    }

    @Test func scratchCampMeasuresFolders() throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appending(path: "scratch-measure-\(UUID().uuidString)")
        try fm.createDirectory(at: folder.appending(path: "sub"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        try Data("hello\n".utf8).write(to: folder.appending(path: "a.txt"))
        try Data("12345".utf8).write(to: folder.appending(path: "sub/b.txt"))
        let measured = try ScratchCamp.measure(folder).get()
        #expect(measured.0 == 2)
        #expect(measured.1 == 11)
        for i in 0...ScratchCamp.maxFiles { fm.createFile(atPath: folder.appending(path: "sub/f\(i)").path, contents: nil) }
        guard case .failure = ScratchCamp.measure(folder) else {
            Issue.record("a folder over the file limit should be refused")
            return
        }
    }
}

extension ShellEngineTests {
    /// The Scratch Camp works on a copy: the script sees the folder's files, and what it changes
    /// doesn't reach the original.
    @MainActor @Test func scratchCampWorksOnACopy() async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appending(path: "scratch-copy-\(UUID().uuidString)")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let original = folder.appending(path: "mine.txt")
        try Data("original\n".utf8).write(to: original)

        let camp = ScratchCamp(engine: engine)
        camp.choose(folder)
        #expect(camp.folderError == nil)
        #expect(camp.rootName == folder.lastPathComponent)
        camp.code = "cat mine.txt\necho changed > mine.txt\nrm -f mine.txt\nls\n"
        camp.run()
        await camp.waitForRun()
        #expect(camp.result?.stdout == "original\n")
        #expect(try String(contentsOf: original, encoding: .utf8) == "original\n")
        camp.terminal.stop()
    }

    @Test func macStandIns() async throws {
        let r = try await engine.run(ShellJob(code: """
            touch README.txt notes.txt
            open -a TextEdit README.txt; echo "open $?"
            open -a TextEdit missing.txt 2>/dev/null; echo "missing $?"
            mdfind -onlyin . -name read | sed 's|.*/||'
            mdfind 'kMDItemKind == "PDF"' 2>/dev/null; echo "query $?"
            """))
        #expect(r.stdout == "open 0\nmissing 1\nREADME.txt\nquery 1\n")
    }
}
