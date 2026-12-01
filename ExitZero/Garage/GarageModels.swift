import Foundation
import Observation

/// The Expansion Engine's state: the line, the pretend folder and variables, the stages, and
/// what real Bash said when asked.
@MainActor @Observable
final class ExpansionEngineModel {
    var line: String { didSet { if line != oldValue { bashArgs = nil; bashError = nil } } }
    var variables: [(name: String, value: String)]
    var files: [String]
    let home = "/Users/mags"
    private(set) var bashArgs: [String]?
    private(set) var bashError: String?
    private(set) var askingBash = false
    private let engine: ShellEngine?

    init(settings: GarageSettings, engine: ShellEngine?) {
        line = settings.line ?? "echo photo{1..3}.jpg $trip *.txt"
        variables = (settings.variables ?? ["trip": "Big Sur"]).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
        files = settings.files ?? ["notes.txt", "route.txt", "photo 1.jpg", "2019/"]
        self.engine = engine
    }

    var context: Expansion.Context {
        Expansion.Context(variables: Dictionary(variables.filter { !$0.name.isEmpty }.map { ($0.name, $0.value) },
                                                uniquingKeysWith: { _, b in b }),
                          files: files.filter { !$0.isEmpty }, home: home)
    }

    var result: Expansion.Result { Expansion.expand(line, context: context) }

    var readings: [String: Double] {
        let r = result
        let args = r.unsupported == nil ? r.argv : (bashArgs ?? [])
        return [
            "args": Double(max(0, args.count - 1)),
            "brace_words": Double(r.braceWords),
            "split": r.splitHappened ? 1 : 0,
            "globbed": r.globMatched ? 1 : 0,
            "unmatched_glob": r.globUnmatched ? 1 : 0,
            "bash_agrees": bashArgs != nil && (r.unsupported != nil || bashArgs == r.argv) ? 1 : 0,
        ]
    }

    /// Runs the same line in real Bash, in the sandbox, and keeps the arguments it produced.
    func askBash() async {
        guard let engine else { bashError = "The shell engine isn't available."; return }
        askingBash = true
        defer { askingBash = false }
        let asked = line
        do {
            let result = try await engine.run(ShellJob(code: Expansion.bashScript(asked, context: context), timeLimit: 5))
            guard asked == line else { return }
            if result.exitCode == 0 {
                bashArgs = Expansion.parseBashOutput(result.stdout, home: home)
                bashError = nil
            } else {
                bashArgs = nil
                bashError = result.stderr.isEmpty ? (result.message ?? "Bash couldn't run that line.") : result.stderr
            }
        } catch {
            bashError = error.localizedDescription
        }
    }
}

/// The Pipeline Garage's state: the stages and the text each one printed, from real commands
/// run in the sandbox in a copy of the glovebox drive.
@MainActor @Observable
final class PipelineGarageModel {
    struct StageOutput: Equatable {
        var stdout: String
        var stderr: String
        var lines: Int { stdout.isEmpty ? 0 : stdout.split(separator: "\n", omittingEmptySubsequences: false).count - (stdout.hasSuffix("\n") ? 1 : 0) }
    }

    var stages: [String]
    private(set) var outputs: [StageOutput] = []
    /// Which stages the outputs belong to (they're stale once a stage is edited).
    private(set) var ranStages: [String] = []
    private(set) var running = false
    private(set) var runError: String?
    private(set) var targetOutput: String?
    let target: String?
    private let engine: ShellEngine?
    private let files: URL?

    init(settings: GarageSettings, engine: ShellEngine?, files: URL?) {
        stages = settings.stages ?? ["cat receipts/fuel-2019.csv", "cut -d, -f2"]
        target = settings.target
        self.engine = engine
        self.files = files
    }

    var isStale: Bool { ranStages != stages }

    var readings: [String: Double] {
        guard !isStale, let last = outputs.last else {
            return ["stages": Double(stages.count), "lines": 0, "matches_target": 0, "errors": 0]
        }
        return [
            "stages": Double(stages.count),
            "lines": Double(last.lines),
            "matches_target": targetOutput != nil && last.stdout == targetOutput ? 1 : 0,
            "errors": outputs.contains { !$0.stderr.isEmpty } ? 1 : 0,
        ]
    }

    /// A Bash script that runs each stage on the previous stage's output (saved to a file, so
    /// each stage's text can be shown), printing every stage's stdout and stderr between markers.
    static func script(_ stages: [String]) -> String {
        var script = "__ez_in=/dev/null\n"
        for (i, stage) in stages.enumerated() {
            let body = stage.trimmingCharacters(in: .whitespaces)
            script += "{ \(body.isEmpty ? "cat" : body)\n} < \"$__ez_in\" > \"$TMPDIR/ez-out-\(i)\" 2> \"$TMPDIR/ez-err-\(i)\"\n"
            script += "__ez_in=\"$TMPDIR/ez-out-\(i)\"\n"
        }
        for i in stages.indices {
            script += "printf '\\036OUT \(i)\\036'; cat \"$TMPDIR/ez-out-\(i)\"; printf '\\036ERR \(i)\\036'; cat \"$TMPDIR/ez-err-\(i)\"\n"
        }
        script += "printf '\\036END\\036'\n"
        return script
    }

    static func parse(_ stdout: String, count: Int) -> [StageOutput] {
        var outputs: [StageOutput] = []
        for i in 0..<count {
            guard let outStart = stdout.range(of: "\u{1E}OUT \(i)\u{1E}"),
                  let errStart = stdout.range(of: "\u{1E}ERR \(i)\u{1E}", range: outStart.upperBound..<stdout.endIndex),
                  let next = stdout.range(of: "\u{1E}", range: errStart.upperBound..<stdout.endIndex) else { break }
            outputs.append(StageOutput(stdout: String(stdout[outStart.upperBound..<errStart.lowerBound]),
                                       stderr: String(stdout[errStart.upperBound..<next.lowerBound])))
        }
        return outputs
    }

    func run() async {
        guard let engine else { runError = "The shell engine isn't available."; return }
        running = true
        defer { running = false }
        let stages = self.stages
        do {
            if targetOutput == nil, let target {
                let result = try await engine.run(ShellJob(code: target + "\n", files: files, timeLimit: 10))
                targetOutput = result.stdout
            }
            let result = try await engine.run(ShellJob(code: Self.script(stages), files: files, timeLimit: 10,
                                                       outputLimit: 1_048_576))
            guard stages == self.stages else { return }
            if result.status != .ok {
                runError = result.message ?? "The pipeline didn't finish."
                outputs = []
            } else {
                runError = nil
                outputs = Self.parse(result.stdout, count: stages.count)
            }
            ranStages = stages
        } catch {
            runError = error.localizedDescription
        }
    }
}
