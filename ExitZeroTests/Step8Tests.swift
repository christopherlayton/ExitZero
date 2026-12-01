import Foundation
import Testing
@testable import ExitZero

@Suite("Finder Translate and Inspection")
struct Step8Tests {
    @Test func finderFramesFollowTheSteps() {
        let scene = FinderScene(folder: "Downloads", items: ["a.HEIC", "b.HEIC", "notes.txt"], steps: [
            .init(action: "new_folder", name: "Photos"),
            .init(action: "select", items: ["a.HEIC", "b.HEIC"]),
            .init(action: "move", items: ["a.HEIC", "b.HEIC"], to: "Photos"),
            .init(action: "rename", to: "read-me.txt", from: "notes.txt"),
            .init(action: "duplicate", items: ["read-me.txt"]),
            .init(action: "trash", items: ["read-me.txt"]),
        ])
        let frames = scene.frames
        #expect(frames.count == 6)
        #expect(frames[0].rows.map(\.name) == ["a.HEIC", "b.HEIC", "notes.txt", "Photos"])
        #expect(frames[1].rows.filter(\.selected).map(\.name) == ["a.HEIC", "b.HEIC"])
        #expect(frames[2].rows.map(\.name) == ["notes.txt", "Photos"])
        #expect(frames[2].rows.first { $0.name == "Photos" }?.contains == 2)
        #expect(frames[3].rows.map(\.name).contains("read-me.txt"))
        #expect(frames[4].rows.map(\.name).contains("read-me copy.txt"))
        #expect(frames[5].rows.map(\.name) == ["Photos", "read-me copy.txt"])
        #expect(frames.map(\.badge).first == "File ▸ New Folder")
    }

    @Test func commonShellCheckCodesHavePlainReasons() {
        for code in [2086, 2164, 2045, 2162, 2034, 2148, 2006, 2016] {
            #expect(ShellCheckReasons.reason(for: code) != nil, "SC\(code)")
        }
    }
}

extension ShellEngineTests {
    @Test func shellCheckRunsInTheSandboxOnTheCode() async throws {
        let code = "#!/usr/bin/env bash\ncd $1\nfor f in $(ls); do echo $f; done\n"
        let result = try await engine.run(Inspection.job(code: code, shell: .bash))
        let inspection = Inspection.parse(result, shell: .bash)
        #expect(inspection.problem == nil)
        #expect(Set(inspection.findings.map(\.code)).isSuperset(of: [2164, 2086, 2045]))
        #expect(inspection.findings.first { $0.code == 2164 }?.line == 2)

        let clean = Inspection.parse(try await engine.run(Inspection.job(code: "#!/usr/bin/env bash\necho \"hi\"\n", shell: .bash)), shell: .bash)
        #expect(clean.isClean)
    }

    @Test func zshCodeGetsASyntaxCheck() async throws {
        let bad = Inspection.parse(try await engine.run(Inspection.job(code: "if true; then\n  echo hi\ndone\n", shell: .zsh)), shell: .zsh)
        #expect(!bad.findings.isEmpty)
        #expect(bad.findings.first?.message.contains("parse error") == true)
        let good = Inspection.parse(try await engine.run(Inspection.job(code: "print -l ${(s:,:)x}\n", shell: .zsh)), shell: .zsh)
        #expect(good.isClean)
    }

    @MainActor @Test func runningAlsoInspects() async throws {
        let model = GameModel(store: .temporary())
        let level = try #require(model.level(id: "pipeline-pass.wrong-town"))
        let session = model.session(for: level)
        session.code = "#!/usr/bin/env bash\ncd receipts\nls\n"
        session.run()
        await session.waitForRun()
        await session.waitForInspection()
        #expect(session.inspection?.findings.map(\.code) == [2164])
    }
}
