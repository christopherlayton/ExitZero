import Foundation
import Observation

// The Garage's second round of tools (Step 10). Permissions Panel, Redirection Plumbing and Exit
// Code Junction are worked out in Swift and tested against real Bash; Glob Garden and Regex Road
// Signs ask the real shell every time, in the sandbox, so they can't disagree with it.

// MARK: - Permissions Panel

/// The nine permission bits of a file, shown as switches, octal (`755`), symbolic
/// (`u=rwx,g=rx,o=rx`) and the `ls -l` column (`-rwxr-xr-x`), all kept in step.
struct Permissions: Equatable, Sendable {
    /// [user, group, other] × [read, write, execute]
    var bits: [[Bool]] = [[true, true, false], [true, false, false], [true, false, false]]
    var isFolder = false

    static let whoNames = ["user (owner)", "group", "others"]
    static let whoLetters = ["u", "g", "o"]
    static let what = ["r", "w", "x"]

    var octal: String {
        bits.map { String(($0[0] ? 4 : 0) + ($0[1] ? 2 : 0) + ($0[2] ? 1 : 0)) }.joined()
    }

    /// Sets the bits from an octal string like "644" (three digits 0–7); returns false if it isn't one.
    mutating func setOctal(_ text: String) -> Bool {
        let digits = text.compactMap { $0.wholeNumberValue }
        guard text.count == 3, digits.count == 3, digits.allSatisfy({ $0 <= 7 }) else { return false }
        bits = digits.map { [$0 & 4 != 0, $0 & 2 != 0, $0 & 1 != 0] }
        return true
    }

    var symbolic: String {
        (0..<3).map { who in
            Self.whoLetters[who] + "=" + (0..<3).compactMap { bits[who][$0] ? Self.what[$0] : nil }.joined()
        }.joined(separator: ",")
    }

    /// The mode column of `ls -l`.
    var lsString: String {
        (isFolder ? "d" : "-") + (0..<3).map { who in (0..<3).map { bits[who][$0] ? Self.what[$0] : "-" }.joined() }.joined()
    }

    var readings: [String: Double] {
        [
            "octal": Double(octal) ?? 0,
            "owner_can_run": bits[0][2] ? 1 : 0,
            "others_can_read": bits[2][0] ? 1 : 0,
            "others_can_write": bits[2][1] ? 1 : 0,
            "is_folder": isFolder ? 1 : 0,
        ]
    }
}

@MainActor @Observable
final class PermissionsPanelModel {
    var permissions = Permissions()
    var octalDraft = "644"

    init(settings: GarageSettings) {
        if let start = settings.mode { _ = permissions.setOctal(start); octalDraft = start }
    }

    func toggle(_ who: Int, _ what: Int) {
        permissions.bits[who][what].toggle()
        octalDraft = permissions.octal
    }

    func applyDraft() { if !permissions.setOctal(octalDraft) { octalDraft = permissions.octal } }

    var readings: [String: Double] { permissions.readings }
}

// MARK: - Redirection Plumbing

/// Where a command's stdout (1) and stderr (2) end up after a list of redirections, applied left
/// to right the way Bash does (a pipe is connected first, then the redirections).
struct Plumbing: Equatable, Sendable {
    enum Target: Hashable, Sendable {
        case screen, null, pipe, file(String)
        var label: String {
            switch self {
            case .screen: "the screen"
            case .null: "/dev/null (thrown away)"
            case .pipe: "the pipe"
            case .file(let name): name
            }
        }
    }

    /// The pieces the tool offers, in the order the learner adds them.
    static let pieces = ["> out.txt", ">> out.txt", "2> err.txt", "2> /dev/null", "2>&1", ">&2", "&> all.txt", "> /dev/null"]

    var redirections: [String] = []
    /// Whether the command's stdout goes into `| cat -n` first.
    var piped = false

    /// The table of where fd 1 and fd 2 point after each step (the first is before any).
    var steps: [(label: String, out: Target, err: Target)] {
        var out: Target = piped ? .pipe : .screen
        var err: Target = .screen
        var result: [(String, Target, Target)] = [(piped ? "| (pipe connected first)" : "start", out, err)]
        for r in redirections {
            switch r {
            case "> out.txt", ">> out.txt": out = .file("out.txt")
            case "> /dev/null": out = .null
            case "2> err.txt": err = .file("err.txt")
            case "2> /dev/null": err = .null
            case "2>&1": err = out
            case ">&2": out = err
            case "&> all.txt": out = .file("all.txt"); err = .file("all.txt")
            default: break
            }
            result.append((r, out, err))
        }
        return result
    }

    var final: (out: Target, err: Target) { let last = steps.last!; return (last.out, last.err) }

    /// The redirections written as Bash would see them.
    var line: String {
        "{ echo out; echo err >&2; }" + (redirections.isEmpty ? "" : " " + redirections.joined(separator: " "))
            + (piped ? " | cat -n" : "")
    }

    var readings: [String: Double] {
        let (out, err) = final
        func isFile(_ t: Target) -> Bool { if case .file = t { return true } else { return false } }
        return [
            "steps": Double(redirections.count),
            "out_in_file": isFile(out) ? 1 : 0,
            "err_in_file": isFile(err) ? 1 : 0,
            "out_on_screen": out == .screen ? 1 : 0,
            "err_on_screen": err == .screen ? 1 : 0,
            "same_file": isFile(out) && out == err ? 1 : 0,
            "err_in_pipe": err == .pipe ? 1 : 0,
            "err_thrown_away": err == .null ? 1 : 0,
        ]
    }
}

@MainActor @Observable
final class RedirectionPlumbingModel {
    var plumbing = Plumbing()
    init(settings: GarageSettings) { plumbing.piped = settings.piped ?? false }
    var readings: [String: Double] { plumbing.readings }
}

// MARK: - Exit Code Junction

/// A chain of commands joined by `&&`, `||` and `;`, driven through the way Bash does: which
/// commands run, the final `$?`, and whether `set -e` stops the script.
struct Junction: Equatable, Sendable {
    struct Stop: Equatable, Sendable, Identifiable {
        var id = UUID()
        /// The command's exit status when it runs (0 succeeds).
        var status: Int
        var negated = false
        var name: String { status == 0 ? "true" : status == 1 ? "false" : "(exit \(status))" }
    }

    var stops: [Stop] = [Stop(status: 0), Stop(status: 1)]
    /// The operator after each stop but the last: "&&", "||" or ";".
    var ops: [String] = ["&&"]
    var setE = false

    struct Outcome: Equatable, Sendable {
        var ran: [Bool]
        var status: Int
        /// `set -e` ended the script after this stop.
        var exitedAt: Int?
    }

    var outcome: Outcome {
        var ran = Array(repeating: false, count: stops.count)
        var status = 0
        var i = 0
        while i < stops.count {
            // One and-or list: from i up to the next ";" (or the end).
            var end = i
            while end < stops.count - 1, ops[end] != ";" { end += 1 }
            var last = i
            var lastRan = true
            for j in i...end {
                if j > i {
                    let op = ops[j - 1]
                    let run = op == "&&" ? status == 0 : status != 0
                    lastRan = run
                    last = j
                    guard run else { continue }
                }
                ran[j] = true
                status = stops[j].status
                if stops[j].negated { status = status == 0 ? 1 : 0 }
                last = j
            }
            // set -e only fires for a failure of the list's last command, if it ran and isn't negated.
            if setE, status != 0, lastRan, last == end, ran[end], !stops[end].negated {
                return Outcome(ran: ran, status: status, exitedAt: end)
            }
            i = end + 1
        }
        return Outcome(ran: ran, status: status, exitedAt: nil)
    }

    /// The chain as a Bash line that prints which stops ran (for checking against real Bash).
    var bashLine: String {
        var parts: [String] = []
        for (index, stop) in stops.enumerated() {
            parts.append("\(stop.negated ? "! " : ""){ echo ran:\(index); (exit \(stop.status)); }")
            if index < ops.count { parts.append(ops[index]) }
        }
        return (setE ? "set -e\n" : "") + parts.joined(separator: " ") + "\necho \"status:$?\"\n"
    }

    var line: String {
        var parts: [String] = []
        for (index, stop) in stops.enumerated() {
            parts.append((stop.negated ? "! " : "") + stop.name)
            if index < ops.count { parts.append(ops[index]) }
        }
        return (setE ? "set -e; " : "") + parts.joined(separator: " ")
    }

    var readings: [String: Double] {
        let o = outcome
        return [
            "commands": Double(stops.count),
            "ran": Double(o.ran.filter { $0 }.count),
            "skipped": Double(o.ran.filter { !$0 }.count),
            "status": Double(o.status),
            "set_e_stopped": o.exitedAt != nil ? 1 : 0,
            "set_e": setE ? 1 : 0,
        ]
    }
}

@MainActor @Observable
final class ExitCodeJunctionModel {
    var junction = Junction()
    init(settings: GarageSettings) {}
    var readings: [String: Double] { junction.readings }

    func add(status: Int) {
        junction.stops.append(.init(status: status))
        junction.ops.append("&&")
    }

    func remove(at index: Int) {
        guard junction.stops.count > 1 else { return }
        junction.stops.remove(at: index)
        junction.ops.remove(at: min(index, junction.ops.count - 1))
    }
}

// MARK: - Glob Garden

/// Files and a pattern; the real shell (Bash or zsh) says which files the pattern matches.
@MainActor @Observable
final class GlobGardenModel {
    var files: [String] { didSet { scheduleRun() } }
    var pattern: String { didSet { scheduleRun() } }
    var shell: ShellKind { didSet { scheduleRun() } }
    /// Bash's `globstar` option (so `**` reaches into folders); zsh always has it.
    var globstar: Bool { didSet { scheduleRun() } }
    private(set) var matches: [String] = []
    /// What the shell did with a pattern that matched nothing.
    private(set) var noMatchNote: String?
    private(set) var running = false
    private(set) var ranPattern: String?
    private let engine: ShellEngine?
    private var task: Task<Void, Never>?

    init(settings: GarageSettings, engine: ShellEngine?) {
        files = settings.files ?? ["IMG_0042.JPG", "img_42.jpeg", "photo 3.jpg", "DSC00012.JPG", "notes.txt",
                                   ".hidden.jpg", "2019/beach.jpg", "2019/route.txt"]
        pattern = settings.line ?? "*.jpg"
        shell = settings.shell ?? .bash
        globstar = false
        self.engine = engine
        scheduleRun()
    }

    var readings: [String: Double] {
        [
            "matches": Double(matches.count),
            "files": Double(files.filter { !$0.isEmpty && !$0.hasSuffix("/") }.count),
            "no_match": ranPattern != nil && matches.isEmpty ? 1 : 0,
            "zsh": shell == .zsh ? 1 : 0,
            "dotfile_matched": matches.contains { $0.split(separator: "/").contains { $0.hasPrefix(".") } } ? 1 : 0,
            "into_folders": matches.contains { $0.contains("/") } ? 1 : 0,
        ]
    }

    func isMatch(_ file: String) -> Bool { matches.contains(file) }

    /// The script: the pattern and file names arrive on stdin (so nothing typed becomes code),
    /// the files are made, and the pattern is expanded unquoted with IFS empty (globbing, no
    /// splitting). In zsh, `${~pat}` turns globbing on for a variable's value.
    static func script(shell: ShellKind, globstar: Bool) -> String {
        let make = """
            IFS= read -r pat
            while IFS= read -r f; do
              [ -n "$f" ] || continue
              case $f in */) mkdir -p "$f" ;; *) mkdir -p "$(dirname "$f")"; touch "$f" ;; esac
            done
            """
        if shell == .zsh {
            return make + "\nfor m in ${~pat}; do printf '%s\\037' \"$m\"; done\n"
        }
        return make + "\n" + (globstar ? "shopt -s globstar\n" : "")
            + "IFS=\nset -- $pat\nfor m in \"$@\"; do printf '%s\\037' \"$m\"; done\n"
    }

    private func scheduleRun() {
        task?.cancel()
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            await self?.run()
        }
    }

    func run() async {
        guard let engine else { return }
        running = true
        defer { running = false }
        let pattern = self.pattern, shell = self.shell
        let input = ([pattern] + files).joined(separator: "\n") + "\n"
        guard let result = try? await engine.run(ShellJob(shell: shell, code: Self.script(shell: shell, globstar: globstar),
                                                          stdin: input, timeLimit: 5)) else { return }
        guard pattern == self.pattern, shell == self.shell else { return }
        var found = result.stdout.components(separatedBy: "\u{1F}").filter { !$0.isEmpty }
        noMatchNote = nil
        if shell == .bash, found == [pattern], !files.contains(pattern) {
            found = []
            noMatchNote = "Bash found no match, so it passed the pattern on unchanged: the command would get `\(pattern)` itself."
        }
        if shell == .zsh, result.stderr.contains("no matches found") {
            noMatchNote = "zsh found no match and stopped with an error: `no matches found: \(pattern)`."
        }
        matches = found
        ranPattern = pattern
    }

    func waitForRun() async { await task?.value }
}

// MARK: - Regex Road Signs

/// A pattern tested against lines by the real tools: `grep` (basic regular expressions),
/// `grep -E` (extended) or a zsh pattern (`[[ $line == pattern ]]`).
@MainActor @Observable
final class RegexRoadSignsModel {
    enum Mode: String, CaseIterable, Identifiable, Sendable {
        case bre, ere, zsh
        var id: Self { self }
        var title: String {
            switch self {
            case .bre: "grep (BRE)"
            case .ere: "grep -E (ERE)"
            case .zsh: "zsh pattern"
            }
        }
    }

    var lines: [String] { didSet { scheduleRun() } }
    var pattern: String { didSet { scheduleRun() } }
    var mode: Mode { didSet { scheduleRun() } }
    /// Line numbers (1-based) that matched.
    private(set) var matched: Set<Int> = []
    /// The matched pieces per line (grep modes), for highlighting.
    private(set) var pieces: [Int: [String]] = [:]
    private(set) var error: String?
    private(set) var ranPattern: String?
    private let engine: ShellEngine?
    private var task: Task<Void, Never>?

    init(settings: GarageSettings, engine: ShellEngine?) {
        lines = settings.files ?? ["2019-07-04,Kanab,UT", "07/04/2019,Moab,UT", "4 Jul 2019,Wall,SD", "date,town,state",
                                   "2021-06-15,Bishop,CA"]
        pattern = settings.line ?? "^[0-9]{4}-"
        mode = settings.regexMode.flatMap(Mode.init(rawValue:)) ?? .ere
        self.engine = engine
        scheduleRun()
    }

    var readings: [String: Double] {
        [
            "matched": Double(matched.count),
            "lines": Double(lines.count),
            "ere": mode == .ere ? 1 : 0,
            "bre": mode == .bre ? 1 : 0,
            "zsh": mode == .zsh ? 1 : 0,
            "error": error == nil ? 0 : 1,
        ]
    }

    /// The pattern arrives on stdin's first line and the lines in a file, so nothing typed
    /// becomes code. grep -n lists matching lines; grep -o -n lists each matched piece.
    static func script(mode: Mode) -> String {
        switch mode {
        case .bre, .ere:
            let e = mode == .ere ? "-E " : ""
            return """
                IFS= read -r pat
                cat > lines.txt
                grep \(e)-n -e "$pat" lines.txt | cut -d: -f1 | tr '\\n' ' '
                printf '\\036'
                grep \(e)-o -n -e "$pat" lines.txt
                exit 0
                """
        case .zsh:
            return """
                IFS= read -r pat
                n=0
                while IFS= read -r line; do
                  (( n++ ))
                  [[ $line == ${~pat} ]] && printf '%d ' $n
                done
                printf '\\036'
                exit 0
                """
        }
    }

    private func scheduleRun() {
        task?.cancel()
        task = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            await self?.run()
        }
    }

    func run() async {
        guard let engine else { return }
        let pattern = self.pattern, mode = self.mode
        let input = ([pattern] + lines).joined(separator: "\n") + "\n"
        guard let result = try? await engine.run(ShellJob(shell: mode == .zsh ? .zsh : .bash, code: Self.script(mode: mode),
                                                          stdin: input, timeLimit: 5)) else { return }
        guard pattern == self.pattern, mode == self.mode else { return }
        let parts = result.stdout.components(separatedBy: "\u{1E}")
        matched = Set((parts.first ?? "").split(separator: " ").compactMap { Int($0) })
        var found: [Int: [String]] = [:]
        if parts.count > 1 {
            for line in parts[1].split(separator: "\n") {
                guard let colon = line.firstIndex(of: ":"), let n = Int(line[..<colon]) else { continue }
                found[n, default: []].append(String(line[line.index(after: colon)...]))
            }
        }
        pieces = found
        error = result.stderr.isEmpty ? nil : result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        ranPattern = pattern
    }

    func waitForRun() async { await task?.value }
}
