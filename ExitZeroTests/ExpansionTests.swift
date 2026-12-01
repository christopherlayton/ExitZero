import Foundation
import Testing
@testable import ExitZero

@Suite("Expansion Engine (model)")
struct ExpansionModelTests {
    let context = Expansion.Context(variables: ["trip": "Big Sur", "n": "4", "empty": ""],
                                    files: ["a.jpg", "b.jpg", "notes.txt", ".hidden.jpg", "2019/", "2019/x.jpg"])

    @Test func stagesAreBashsOrder() {
        let result = Expansion.expand("echo {1..2} $trip *.jpg", context: context)
        #expect(result.unsupported == nil)
        #expect(result.stages.map(\.title) == ["Your line", "1. Brace expansion", "2. Tilde, variables and arithmetic",
                                               "3. Word splitting", "4. Pathname expansion", "5. Quote removal"])
        #expect(result.argv == ["echo", "1", "2", "Big", "Sur", "a.jpg", "b.jpg"])
        #expect(result.splitHappened)
        #expect(result.globMatched)
        #expect(result.braceWords == 1)
    }

    @Test func linesItDoesntModelSaySo() {
        for line in ["echo $(date)", "ls | wc -l", "echo `pwd`", "echo $@", "echo ${trip/Big/Little}"] {
            #expect(Expansion.expand(line, context: context).unsupported != nil, "\(line)")
        }
    }
}

/// The engine against real Bash, in the sandbox (part of the serialized engine suite).
extension ShellEngineTests {
    @Test func theExpansionEngineAgreesWithBash() async throws {
        let context = Expansion.Context(
            variables: ["trip": "Big Sur", "n": "4", "empty": "", "spaces": "  a   b  ", "glob": "*.jpg", "file": "my photo.jpg"],
            files: ["a.jpg", "b.jpg", "notes.txt", ".hidden.jpg", "my photo.jpg", "2019/", "2019/x.jpg", "2019/y.txt",
                    "Z.jpg", "_x.jpg", "1.jpg", "C.JPG"])
        let lines = [
            "echo hello world", "echo 'hello   world'", "echo \"hello   world\"", "echo hello\\ world",
            "echo $trip", "echo \"$trip\"", "echo '$trip'", "echo ${trip}s", "echo \"${trip}s\"",
            "echo $empty x", "echo \"$empty\" x", "echo \"\" x", "echo $spaces", "echo \"$spaces\"",
            "echo ${#trip}", "echo ${nope:-default}", "echo ${empty:-default}", "echo ${empty-default}",
            "echo $((n + 1))", "echo $((n * (n - 1) / 2 % 5))", "echo $((-n))", "echo \"$((n+n))\"",
            "echo {a,b,c}", "echo photo{1..3}.jpg", "echo {01..03}", "echo {5..1}", "echo {a..e..2}", "echo {x}",
            "echo '{a,b}'", "echo a{,b}", "echo {1..3}$n",
            "echo *.jpg", "echo '*.jpg'", "echo \"*.jpg\"", "echo *.nothing", "echo .*.jpg", "echo 2019/*",
            "echo ?.jpg", "echo [ab].jpg", "echo [!a].jpg", "echo $glob", "echo \"$glob\"",
            "echo ~", "echo ~/trips", "echo '~'", "echo \"~\"",
            "ls $file", "ls \"$file\"", "echo *", "echo *.[jJ][pP][gG]", "echo pre\"$trip\"post", "echo $trip\"$trip\"",
        ]
        for line in lines {
            let model = Expansion.expand(line, context: context)
            #expect(model.unsupported == nil, "\(line): \(model.unsupported ?? "")")
            let result = try await engine.run(ShellJob(code: Expansion.bashScript(line, context: context)))
            #expect(result.exitCode == 0, "\(line): \(result.stderr)")
            let bash = Expansion.parseBashOutput(result.stdout, home: context.home)
            #expect(model.argv == bash, "\(line)\n  model: \(model.argv)\n  bash:  \(bash)")
        }
    }
}
