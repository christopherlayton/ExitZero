import Foundation
import Testing
@testable import ExitZero

@Suite("Garage tools, round 2 (models)")
struct GarageTools2ModelTests {
    @Test func permissionsStayInStep() {
        var p = Permissions()
        #expect(p.octal == "644")
        #expect(p.lsString == "-rw-r--r--")
        let ok = p.setOctal("750")
        #expect(ok)
        #expect(p.symbolic == "u=rwx,g=rx,o=")
        let bad = p.setOctal("8")
        #expect(!bad)
        p.isFolder = true
        #expect(p.lsString == "drwxr-x---")
    }

    @Test func plumbingFollowsBashsOrder() {
        var p = Plumbing()
        p.redirections = ["> out.txt", "2>&1"]
        #expect(p.final == (.file("out.txt"), .file("out.txt")))
        p.redirections = ["2>&1", "> out.txt"]
        #expect(p.final == (.file("out.txt"), .screen))
        p.redirections = []
        p.piped = true
        p.redirections = ["2>&1"]
        #expect(p.final == (.pipe, .pipe))
    }
}

/// The tools against real Bash and zsh, in the sandbox (part of the serialized engine suite).
extension ShellEngineTests {
    @Test func permissionsMatchLsMinusL() async throws {
        for mode in ["644", "755", "600", "700", "751", "444", "000", "777"] {
            var p = Permissions()
            _ = p.setOctal(mode)
            let result = try await engine.run(ShellJob(code: "touch f\nchmod \(mode) f\nls -l f | cut -c1-10\n"))
            #expect(result.stdout == p.lsString + "\n", "\(mode)")
        }
    }

    @Test func plumbingMatchesBash() async throws {
        let cases: [[String]] = [[], ["> out.txt"], ["2> err.txt"], ["> out.txt", "2>&1"], ["2>&1", "> out.txt"],
                                 ["&> all.txt"], ["2> /dev/null"], [">&2"], ["> /dev/null", "2>&1"], ["2>&1", ">&2"]]
        for redirections in cases {
            for piped in [false, true] {
                var p = Plumbing()
                p.redirections = redirections
                p.piped = piped
                let script = p.line + "\nfor f in out.txt err.txt all.txt; do [ -f \"$f\" ] && printf '%s=' \"$f\" && tr '\\n' ' ' < \"$f\"; done; true\n"
                let r = try await engine.run(ShellJob(code: script))
                func whereIs(_ word: String) -> Plumbing.Target {
                    if r.stdout.contains("     1\t\(word)") || r.stdout.contains("\t\(word)") { return .pipe }
                    for f in ["out.txt", "err.txt", "all.txt"] where r.stdout.contains("\(f)=") {
                        let after = r.stdout.components(separatedBy: "\(f)=")[1].components(separatedBy: ".txt=")[0]
                        if after.split(separator: " ").contains(Substring(word)) { return .file(f) }
                    }
                    if r.stdout.split(separator: "\n").contains(Substring(word)) { return .screen }
                    if r.stderr.split(separator: "\n").contains(Substring(word)) { return .screen }
                    return .null
                }
                let model = p.final
                #expect(whereIs("out") == model.out, "\(p.line): out")
                #expect(whereIs("err") == model.err, "\(p.line): err")
                // Which screen stream: stdout vs stderr of the job.
                if model.err == .screen { #expect(r.stderr.contains("err") || r.stdout.contains("err"), "\(p.line)") }
            }
        }
    }

    @Test func theJunctionMatchesBash() async throws {
        let chains: [([Int], [String], [Bool])] = [
            ([0, 1], ["&&"], [false, false]), ([1, 0], ["&&"], [false, false]), ([1, 0], ["||"], [false, false]),
            ([0, 0], ["||"], [false, false]), ([1, 0, 0], ["&&", "||"], [false, false, false]),
            ([0, 1, 0], ["&&", "||"], [false, false, false]), ([1, 1, 0], [";", "&&"], [false, false, false]),
            ([1, 0], ["&&"], [true, false]), ([2, 0], [";"], [false, false]), ([0, 1], ["&&"], [false, true]),
        ]
        for setE in [false, true] {
            for (statuses, ops, negated) in chains {
                var j = Junction()
                j.stops = zip(statuses, negated).map { Junction.Stop(status: $0, negated: $1) }
                j.ops = ops
                j.setE = setE
                let r = try await engine.run(ShellJob(code: j.bashLine))
                let ran = (0..<statuses.count).map { r.stdout.contains("ran:\($0)\n") }
                let o = j.outcome
                #expect(ran == o.ran, "\(j.line)")
                if o.exitedAt != nil {
                    #expect(!r.stdout.contains("status:"), "\(j.line) should stop")
                    #expect(r.exitCode == o.status, "\(j.line)")
                } else {
                    #expect(r.stdout.contains("status:\(o.status)\n"), "\(j.line): \(r.stdout)")
                }
            }
        }
    }

    @MainActor @Test func theGlobGardenAsksTheRealShell() async throws {
        let model = GlobGardenModel(settings: GarageSettings(line: "*.jpg", files: ["a.jpg", "B.JPG", ".h.jpg", "x/y.jpg", "n.txt"]),
                                    engine: engine)
        await model.waitForRun()
        #expect(model.matches == ["a.jpg"])
        model.pattern = "*.[jJ][pP][gG]"
        await model.waitForRun()
        #expect(model.matches == ["a.jpg", "B.JPG"])
        model.pattern = "*.nothing"
        await model.waitForRun()
        #expect(model.matches.isEmpty)
        #expect(model.noMatchNote?.contains("unchanged") == true)
        model.shell = .zsh
        await model.waitForRun()
        #expect(model.noMatchNote?.contains("no matches found") == true)
        model.pattern = "**/*.jpg"
        await model.waitForRun()
        #expect(model.matches == ["a.jpg", "x/y.jpg"])
    }

    @MainActor @Test func regexRoadSignsUseRealGrep() async throws {
        let model = RegexRoadSignsModel(settings: GarageSettings(line: "^[0-9]{4}-", files: ["2019-07-04,Kanab", "07/04/2019,Moab", "date,town"],
                                                                 regexMode: "ere"), engine: engine)
        await model.waitForRun()
        #expect(model.matched == [1])
        #expect(model.pieces[1] == ["2019-"])
        model.mode = .bre
        await model.waitForRun()
        #expect(model.matched.isEmpty)   // in basic regex, {4} is literal text
        model.mode = .zsh
        model.pattern = "*Moab*"
        await model.waitForRun()
        #expect(model.matched == [2])
    }
}
