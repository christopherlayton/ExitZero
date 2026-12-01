import Foundation

// Step 13's Garage tools: Process Tree, PATH Finder and Cron Clock. Process Tree and PATH Finder
// are worked out in Swift and tested against real Bash (and zsh) in the sandbox; Cron Clock is
// pure date arithmetic (macOS's cron can't be run in the sandbox), tested on known schedules.

// MARK: - Process Tree

/// A short script of variable assignments, `export`s and `echo`s, with subshells, child shells,
/// pipes and background jobs opened and closed around them. Works out which process holds which
/// variable, and what each `echo` prints, the way Bash (or zsh) does.
struct ProcessTree: Equatable, Sendable {
    enum Kind: String, CaseIterable, Sendable, Identifiable {
        case subshell, child, pipe, background
        var id: Self { self }

        var title: String {
            switch self {
            case .subshell: "( … ) subshell"
            case .child: "child shell"
            case .pipe: "… | { … } pipe"
            case .background: "{ … } & job"
            }
        }

        /// Whether this starts a separate process in `shell`. zsh runs the last part of a
        /// pipeline in the current shell; Bash runs every part in a subshell.
        func isSeparate(in shell: ShellKind) -> Bool { !(self == .pipe && shell == .zsh) }
    }

    enum Op: Equatable, Sendable {
        case set(String, String)
        case export(String)
        case show(String)
        case open(Kind)
        case close
    }

    struct Step: Equatable, Sendable, Identifiable {
        var id = UUID()
        var op: Op
    }

    var steps: [Step] = [
        Step(op: .set("trip", "Utah")),
        Step(op: .open(.subshell)),
        Step(op: .set("trip", "Maine")),
        Step(op: .show("trip")),
        Step(op: .close),
        Step(op: .show("trip")),
    ]
    var shell: ShellKind = .bash

    static func isName(_ text: String) -> Bool {
        text.range(of: #"^[A-Za-z_][A-Za-z0-9_]*$"#, options: .regularExpression) != nil
    }

    static func isValue(_ text: String) -> Bool {
        text.range(of: #"^[A-Za-z0-9_.-]*$"#, options: .regularExpression) != nil
    }

    /// One process (or, for a zsh pipe, a group running in its parent's process).
    struct Node: Equatable, Sendable, Identifiable {
        let id: Int
        let kind: Kind?
        let parent: Int?
        let depth: Int
        let separate: Bool
        var vars: [String: String]
        var exported: Set<String>
        /// zsh: exported while unset, so set to "" here but not passed to children until assigned.
        var exportOnSet: Set<String> = []
    }

    struct Line: Equatable, Sendable {
        let node: Int
        let depth: Int
        let text: String
    }

    struct Outcome: Equatable, Sendable {
        var nodes: [Node] = []
        var printed: [Line] = []
        /// The step index that opened each node (nil for the main shell).
        var opened: [Int: Int] = [:]
        var changeLost = false
        var changeKept = false
        var childSawExport = false
        var childMissedVar = false
    }

    var outcome: Outcome {
        var out = Outcome()
        out.nodes = [Node(id: 0, kind: nil, parent: nil, depth: 0, separate: true, vars: [:], exported: [])]
        var stack = [0]
        /// For each node: vars changed inside closed descendants that ran separately, with the
        /// value they had there (to spot a change that was lost), and inside shared groups.
        var lost: [Int: [String: String]] = [:]
        var kept: [Int: Set<String>] = [:]
        var changedHere: [Int: [String: String]] = [:]

        func close(_ out: inout Outcome, _ stack: inout [Int]) {
            guard stack.count > 1 else { return }
            let id = stack.removeLast()
            let node = out.nodes[id]
            let parent = stack.last!
            let changes = changedHere[id] ?? [:]
            if node.separate {
                for (name, value) in changes where out.nodes[parent].vars[name] != value { lost[parent, default: [:]][name] = value }
            } else {
                out.nodes[parent].vars = node.vars
                out.nodes[parent].exported = node.exported
                out.nodes[parent].exportOnSet = node.exportOnSet
                for (name, value) in changes {
                    changedHere[parent, default: [:]][name] = value
                    kept[parent, default: []].insert(name)
                }
            }
        }

        for (index, step) in steps.enumerated() {
            let current = stack.last!
            switch step.op {
            case .set(let name, let value):
                out.nodes[current].vars[name] = value
                if out.nodes[current].exportOnSet.remove(name) != nil { out.nodes[current].exported.insert(name) }
                changedHere[current, default: [:]][name] = value
                lost[current]?[name] = nil
            case .export(let name):
                // zsh's `export x` on an unset x sets it to the empty string in this shell, but
                // (tested) children don't get it until it's assigned. Bash leaves it unset.
                if shell == .zsh, out.nodes[current].vars[name] == nil {
                    out.nodes[current].vars[name] = ""
                    out.nodes[current].exportOnSet.insert(name)
                    changedHere[current, default: [:]][name] = ""
                } else {
                    out.nodes[current].exported.insert(name)
                }
            case .show(let name):
                let node = out.nodes[current]
                let value = node.vars[name]
                out.printed.append(Line(node: current, depth: node.depth, text: value.map { "\(name)=\($0)" } ?? "\(name) is not set"))
                if let was = lost[current]?[name], was != value { out.changeLost = true }
                if kept[current]?.contains(name) == true, value != nil { out.changeKept = true }
                // Inside a child shell (or a group within one), did it get the parent's variable?
                if let childID = Self.enclosingChild(of: current, in: out.nodes), let parentID = out.nodes[childID].parent {
                    let parentNode = out.nodes[parentID]
                    if value != nil, parentNode.exported.contains(name), changedHere[current]?[name] == nil { out.childSawExport = true }
                    if value == nil, parentNode.vars[name] != nil, !parentNode.exported.contains(name) { out.childMissedVar = true }
                }
            case .open(let kind):
                let parent = out.nodes[current]
                let separate = kind.isSeparate(in: shell)
                let vars = kind == .child ? parent.vars.filter { parent.exported.contains($0.key) } : parent.vars
                let exported = kind == .child ? Set(vars.keys) : parent.exported
                let id = out.nodes.count
                out.nodes.append(Node(id: id, kind: kind, parent: current, depth: parent.depth + 1, separate: separate,
                                      vars: vars, exported: exported, exportOnSet: kind == .child ? [] : parent.exportOnSet))
                out.opened[id] = index
                stack.append(id)
            case .close:
                close(&out, &stack)
            }
        }
        while stack.count > 1 { close(&out, &stack) }
        return out
    }

    private static func enclosingChild(of id: Int, in nodes: [Node]) -> Int? {
        var node: Int? = id
        while let n = node {
            if nodes[n].kind == .child { return n }
            node = nodes[n].parent
        }
        return nil
    }

    /// Steps with their nesting depth (for the editor), closing unclosed groups in the count.
    var depths: [Int] {
        var depth = 0
        return steps.map { step in
            switch step.op {
            case .open: defer { depth += 1 }; return depth
            case .close: depth = max(0, depth - 1); return depth
            default: return depth
            }
        }
    }

    /// The steps as a real script for `shell` (also what the tool shows).
    var script: String {
        var lines: [String] = []
        var stack: [(Kind, String)] = []
        var heredocs = 0
        let program = shell == .zsh ? "zsh" : "bash"
        for step in steps {
            switch step.op {
            case .set(let name, let value): lines.append("\(name)=\(value)")
            case .export(let name): lines.append("export \(name)")
            case .show(let name):
                lines.append("if [ -n \"${\(name)+set}\" ]; then echo \"\(name)=$\(name)\"; else echo \"\(name) is not set\"; fi")
            case .open(let kind):
                var end = ""
                switch kind {
                case .subshell: lines.append("("); end = ")"
                case .child:
                    heredocs += 1
                    lines.append("\(program) <<'EZ_\(heredocs)'"); end = "EZ_\(heredocs)"
                case .pipe: lines.append("true | {"); end = "}"
                case .background: lines.append("{"); end = "} &\nwait"
                }
                lines.append(":")
                stack.append((kind, end))
            case .close:
                if let (_, end) = stack.popLast() { lines.append(end) }
            }
        }
        while let (_, end) = stack.popLast() { lines.append(end) }
        return lines.joined(separator: "\n") + "\n"
    }

    /// The script as shown: `if … fi` echo lines read more simply as `echo "$name"`.
    var displayScript: String {
        script.split(separator: "\n", omittingEmptySubsequences: false).compactMap { line -> String? in
            if line == ":" { return nil }
            if line.hasPrefix("if [ -n \"${"), let name = line.split(separator: "{").dropFirst().first?.split(separator: "+").first {
                return "echo \"\(name)=$\(name)\""
            }
            return String(line)
        }.joined(separator: "\n")
    }

    var readings: [String: Double] {
        let o = outcome
        let started = o.nodes.dropFirst()
        return [
            "processes": Double(started.filter(\.separate).count),
            "subshells": Double(started.filter { $0.separate && $0.kind != .child }.count),
            "children": Double(started.filter { $0.kind == .child }.count),
            "exported": Double(o.nodes[0].exported.count),
            "shows": Double(o.printed.count),
            "change_lost": o.changeLost ? 1 : 0,
            "change_kept": o.changeKept ? 1 : 0,
            "child_saw_export": o.childSawExport ? 1 : 0,
            "child_missed_var": o.childMissedVar ? 1 : 0,
            "zsh": shell == .zsh ? 1 : 0,
        ]
    }
}

@MainActor @Observable
final class ProcessTreeModel {
    var tree = ProcessTree()
    /// What real Bash or zsh printed for the current script (nil until asked, or after a change).
    private(set) var realOutput: [String]?
    private(set) var running = false
    private let engine: ShellEngine?

    init(settings: GarageSettings, engine: ShellEngine?) {
        self.engine = engine
        if let shell = settings.shell { tree.shell = shell }
    }

    var readings: [String: Double] {
        var r = tree.readings
        r["shell_agrees"] = realOutput == tree.outcome.printed.map(\.text) ? 1 : 0
        return r
    }

    func add(_ op: ProcessTree.Op, at index: Int? = nil) {
        let i = index ?? tree.steps.count
        tree.steps.insert(.init(op: op), at: min(i, tree.steps.count))
        realOutput = nil
    }

    func remove(at index: Int) {
        guard tree.steps.indices.contains(index) else { return }
        tree.steps.remove(at: index)
        realOutput = nil
    }

    func move(from index: Int, by offset: Int) {
        let to = index + offset
        guard tree.steps.indices.contains(index), tree.steps.indices.contains(to) else { return }
        tree.steps.swapAt(index, to)
        realOutput = nil
    }

    func changed() { realOutput = nil }

    /// Runs the script in the real shell, in the sandbox.
    func askShell() async {
        guard let engine else { return }
        running = true
        defer { running = false }
        let tree = self.tree
        guard let result = try? await engine.run(ShellJob(shell: tree.shell, code: tree.script, timeLimit: 5)) else { return }
        guard tree == self.tree else { return }
        realOutput = result.stdout.split(separator: "\n").map(String.init)
    }
}

// MARK: - PATH Finder

/// How Bash finds what a command name means: alias, then keyword, function, builtin, and last the
/// folders in `$PATH`, in order (`type -a` lists them all; the first is what runs).
struct PathFinder: Equatable, Sendable {
    struct Folder: Equatable, Sendable, Identifiable {
        var id = UUID()
        var path: String
        var commands: [String]
    }

    enum Candidate: Equatable, Sendable {
        case alias(String), keyword, function, builtin, file(String)

        var kindCode: Int {
            switch self {
            case .alias: 1
            case .keyword: 2
            case .function: 3
            case .builtin: 4
            case .file: 5
            }
        }

        var text: String {
            switch self {
            case .alias(let value): "an alias for `\(value)`"
            case .keyword: "a shell keyword"
            case .function: "a function"
            case .builtin: "a shell builtin"
            case .file(let path): path
            }
        }
    }

    var name = "python3"
    var aliases: [String: String] = ["ll": "ls -l"]
    var functions: [String] = ["cdtrip"]
    var folders: [Folder] = [
        Folder(path: "/Users/mags/bin", commands: ["where.sh"]),
        Folder(path: "/opt/homebrew/bin", commands: ["bash", "python3", "jq"]),
        Folder(path: "/usr/bin", commands: ["python3", "ls", "cd", "grep", "echo"]),
        Folder(path: "/bin", commands: ["ls", "echo", "bash", "zsh"]),
    ]

    /// Bash builtins the tool knows (checked against Bash 5.3 by a test).
    static let builtins: Set<String> = [
        "alias", "bg", "builtin", "cd", "command", "declare", "echo", "eval", "exec", "exit", "export", "false",
        "fg", "getopts", "hash", "help", "history", "jobs", "kill", "let", "local", "mapfile", "printf", "pwd",
        "read", "readarray", "readonly", "return", "set", "shift", "shopt", "source", "test", "trap", "true",
        "type", "typeset", "ulimit", "umask", "unalias", "unset", "wait", ".", ":", "[",
    ]

    /// Bash keywords (reserved words).
    static let keywords: Set<String> = [
        "if", "then", "else", "elif", "fi", "case", "esac", "for", "select", "while", "until", "do", "done",
        "in", "function", "time", "{", "}", "!", "[[", "]]", "coproc",
    ]

    static func isWord(_ text: String) -> Bool {
        text.range(of: #"^[A-Za-z0-9_][A-Za-z0-9_.+-]*$"#, options: .regularExpression) != nil
    }

    static func isAliasValue(_ text: String) -> Bool {
        !text.isEmpty && text.range(of: #"^[A-Za-z0-9 _./~=-]*$"#, options: .regularExpression) != nil
    }

    static func isFolder(_ text: String) -> Bool {
        text.range(of: #"^(/[A-Za-z0-9_.-]+)+$"#, options: .regularExpression) != nil
    }

    /// Everything the name could mean, in the order Bash tries them (`type -a`).
    var candidates: [Candidate] {
        var list: [Candidate] = []
        if let value = aliases[name] { list.append(.alias(value)) }
        if Self.keywords.contains(name) { list.append(.keyword) }
        if functions.contains(name) { list.append(.function) }
        if Self.builtins.contains(name) { list.append(.builtin) }
        var seen = Set<String>()
        for folder in folders where folder.commands.contains(name) && seen.insert(folder.path).inserted {
            list.append(.file(folder.path + "/" + name))
        }
        return list
    }

    var pathValue: String { folders.map(\.path).joined(separator: ":") }

    /// A Bash script that builds the scene in the work folder (each folder at `$PWD<path>`, each
    /// command an executable file) and prints `type -a`. The first line is `$PWD`, so paths can be
    /// mapped back. Only names and values that pass the checks above are used.
    var bashScript: String {
        var lines = ["printf '%s\\n' \"$PWD\"", "shopt -s expand_aliases"]
        for folder in folders where Self.isFolder(folder.path) {
            lines.append("mkdir -p \"$PWD\(folder.path)\"")
            for command in folder.commands where Self.isWord(command) {
                lines.append("printf '#!/bin/sh\\n' > \"$PWD\(folder.path)/\(command)\"; chmod +x \"$PWD\(folder.path)/\(command)\"")
            }
        }
        // Functions before aliases: an alias would be expanded in `name() {`.
        for function in functions.sorted() where Self.isWord(function) { lines.append("function \(function) { :; }") }
        for (alias, value) in aliases.sorted(by: { $0.key < $1.key }) where Self.isWord(alias) && Self.isAliasValue(value) {
            lines.append("alias \(alias)='\(value)'")
        }
        let path = folders.filter { Self.isFolder($0.path) }.map { "$PWD" + $0.path }.joined(separator: ":")
        lines.append("PATH=\"\(path)\"")
        lines.append("hash -r")
        lines.append(Self.isWord(name) ? "type -a \(name)" : "false")
        return lines.joined(separator: "\n") + "\n"
    }

    /// Reads `type -a` output back into candidates.
    static func parse(typeOutput: String, name: String) -> [Candidate] {
        var lines = typeOutput.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard !lines.isEmpty else { return [] }
        let pwd = lines.removeFirst()
        let prefix = "\(name) is "
        return lines.compactMap { line in
            guard line.hasPrefix(prefix) else { return nil }
            let rest = String(line.dropFirst(prefix.count))
            if rest.hasPrefix("aliased to `"), rest.hasSuffix("'") {
                return .alias(String(rest.dropFirst("aliased to `".count).dropLast()))
            }
            switch rest {
            case "a shell keyword": return .keyword
            case "a function": return .function
            case "a shell builtin": return .builtin
            default:
                return rest.hasPrefix(pwd + "/") ? .file(String(rest.dropFirst(pwd.count))) : .file(rest)
            }
        }
    }

    var readings: [String: Double] {
        let list = candidates
        var firstFolder = 0
        if case .file(let path)? = list.first {
            firstFolder = (folders.firstIndex { path == $0.path + "/" + name } ?? -1) + 1
        }
        return [
            "found": list.isEmpty ? 0 : 1,
            "kind": Double(list.first?.kindCode ?? 0),
            "candidates": Double(list.count),
            "shadowed": list.count > 1 ? 1 : 0,
            "first_folder": Double(firstFolder),
            "runs_from_system": {
                guard case .file(let path)? = list.first else { return 0 }
                return ["/usr/bin/", "/bin/", "/usr/sbin/", "/sbin/"].contains { path.hasPrefix($0) } ? 1 : 0
            }(),
            "path_folders": Double(folders.count),
        ]
    }
}

@MainActor @Observable
final class PathFinderModel {
    var finder = PathFinder() { didSet { if finder != oldValue { realCandidates = nil } } }
    private(set) var realCandidates: [PathFinder.Candidate]?
    private(set) var running = false
    private let engine: ShellEngine?

    init(settings: GarageSettings, engine: ShellEngine?) {
        self.engine = engine
        if let name = settings.line { finder.name = name }
    }

    var readings: [String: Double] {
        var r = finder.readings
        r["bash_agrees"] = realCandidates == finder.candidates ? 1 : 0
        return r
    }

    func moveFolder(from index: Int, by offset: Int) {
        let to = index + offset
        guard finder.folders.indices.contains(index), finder.folders.indices.contains(to) else { return }
        finder.folders.swapAt(index, to)
    }

    func askBash() async {
        guard let engine else { return }
        running = true
        defer { running = false }
        let finder = self.finder
        guard let result = try? await engine.run(ShellJob(code: finder.bashScript, timeLimit: 5)) else { return }
        guard finder == self.finder else { return }
        realCandidates = PathFinder.parse(typeOutput: result.stdout, name: finder.name)
    }
}

// MARK: - Cron Clock

/// A five-field cron line (as macOS's cron reads it), its next run times, and the same schedule
/// as a launchd `StartCalendarInterval`.
struct CronSchedule: Equatable, Sendable {
    struct Field: Equatable, Sendable {
        var values: Set<Int>
        /// The field starts with `*` (cron treats day-of-month and weekday differently then).
        var star: Bool
    }

    var minute: Field
    var hour: Field
    var day: Field
    var month: Field
    var weekday: Field

    static let monthNames = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    static let dayNames = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    static let nicknames = ["@yearly": "0 0 1 1 *", "@annually": "0 0 1 1 *", "@monthly": "0 0 1 * *",
                            "@weekly": "0 0 * * 0", "@daily": "0 0 * * *", "@midnight": "0 0 * * *", "@hourly": "0 * * * *"]

    struct ParseError: Error, Equatable, Sendable { let message: String }

    static func parse(_ line: String) -> Result<CronSchedule, ParseError> {
        var text = line.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("@") {
            guard let expanded = nicknames[text.lowercased()] else {
                return .failure(.init(message: text.lowercased() == "@reboot"
                                      ? "@reboot runs once when cron starts, so there are no times to show."
                                      : "Unknown nickname \(text). Try @hourly, @daily, @weekly, @monthly or @yearly."))
            }
            text = expanded
        }
        let parts = text.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard parts.count == 5 else {
            return .failure(.init(message: "A cron schedule has five fields: minute hour day-of-month month weekday (found \(parts.count))."))
        }
        let specs: [(String, ClosedRange<Int>, [String]?)] = [
            ("minute", 0...59, nil), ("hour", 0...23, nil), ("day of month", 1...31, nil),
            ("month", 1...12, monthNames), ("weekday", 0...7, dayNames),
        ]
        var fields: [Field] = []
        for (part, (label, range, names)) in zip(parts, specs) {
            switch parseField(part, range: range, names: names, nameBase: label == "month" ? 1 : 0) {
            case .success(let values): fields.append(Field(values: values, star: part.hasPrefix("*")))
            case .failure(let error): return .failure(.init(message: "\(label.capitalized) field `\(part)`: \(error.message)"))
            }
        }
        var weekday = fields[4]
        if weekday.values.contains(7) { weekday.values.remove(7); weekday.values.insert(0) }
        return .success(CronSchedule(minute: fields[0], hour: fields[1], day: fields[2], month: fields[3], weekday: weekday))
    }

    private static func parseField(_ text: String, range: ClosedRange<Int>, names: [String]?, nameBase: Int) -> Result<Set<Int>, ParseError> {
        func number(_ s: Substring) -> Int? {
            if let n = Int(s) { return n }
            if let names, let i = names.firstIndex(of: s.lowercased()) { return i + nameBase }
            return nil
        }
        var values = Set<Int>()
        for item in text.split(separator: ",", omittingEmptySubsequences: false) {
            let pieces = item.split(separator: "/", omittingEmptySubsequences: false)
            guard pieces.count <= 2, !pieces[0].isEmpty else { return .failure(.init(message: "`\(item)` isn't a value, range or step.")) }
            var step = 1
            if pieces.count == 2 {
                guard let s = Int(pieces[1]), s > 0 else { return .failure(.init(message: "the step after / must be a whole number above 0.")) }
                step = s
            }
            var low = range.lowerBound, high = range.upperBound
            if pieces[0] == "*" {
            } else if let dash = pieces[0].firstIndex(of: "-") {
                guard let a = number(pieces[0][..<dash]), let b = number(pieces[0][pieces[0].index(after: dash)...]) else {
                    return .failure(.init(message: "`\(pieces[0])` isn't a range like 1-5."))
                }
                low = a; high = b
            } else {
                guard let a = number(pieces[0]) else { return .failure(.init(message: "`\(pieces[0])` isn't a number.")) }
                guard pieces.count == 1 else { return .failure(.init(message: "a step needs * or a range before it, like */15 or 0-30/10.")) }
                low = a; high = a
            }
            guard range.contains(low), range.contains(high) else {
                return .failure(.init(message: "values must be from \(range.lowerBound) to \(range.upperBound)."))
            }
            guard low <= high else { return .failure(.init(message: "a range must go from low to high.")) }
            values.formUnion(stride(from: low, through: high, by: step))
        }
        return .success(values)
    }

    /// Whether the job runs on this day. As in cron: if day-of-month or weekday starts with `*`,
    /// both must match; if both are restricted, either one is enough.
    func runs(day: Int, month: Int, weekday: Int) -> Bool {
        guard self.month.values.contains(month) else { return false }
        let d = self.day.values.contains(day), w = self.weekday.values.contains(weekday)
        return self.day.star || self.weekday.star ? d && w : d || w
    }

    /// Run times after `start` (to the minute), up to `limit` of them and no later than `until`.
    func runs(after start: Date, limit: Int, until end: Date? = nil, calendar: Calendar) -> [Date] {
        var result: [Date] = []
        let hours = hour.values.sorted(), minutes = minute.values.sorted()
        guard var day = calendar.date(from: calendar.dateComponents([.year, .month, .day], from: start)) else { return [] }
        for _ in 0..<(366 * 8) {
            let c = calendar.dateComponents([.year, .month, .day, .weekday], from: day)
            if runs(day: c.day!, month: c.month!, weekday: c.weekday! - 1) {
                for h in hours {
                    for m in minutes {
                        var comps = DateComponents(year: c.year, month: c.month, day: c.day, hour: h, minute: m)
                        comps.timeZone = calendar.timeZone
                        guard let date = calendar.date(from: comps), calendar.component(.hour, from: date) == h else { continue }
                        if date <= start { continue }
                        if let end, date > end { return result }
                        result.append(date)
                        if result.count >= limit { return result }
                    }
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
            if let end, day > end { break }
        }
        return result
    }

    /// launchd's `StartCalendarInterval`: one dictionary per combination of the restricted fields
    /// (a missing key is a wildcard). Nil when there would be more than `limit`.
    func launchdEntries(limit: Int = 48) -> [[(String, Int)]]? {
        let keyed: [(String, Field)] = [("Month", month), ("Day", day), ("Weekday", weekday), ("Hour", hour), ("Minute", minute)]
        var combos: [[(String, Int)]] = [[]]
        for (key, field) in keyed where !field.star || field.values.count < Self.fullCount(key) {
            let values = field.values.sorted()
            guard combos.count * values.count <= limit else { return nil }
            combos = combos.flatMap { combo in values.map { combo + [(key, $0)] } }
        }
        return combos
    }

    var launchdEntryCount: Int {
        let keyed: [(String, Field)] = [("Month", month), ("Day", day), ("Weekday", weekday), ("Hour", hour), ("Minute", minute)]
        return keyed.filter { !$0.1.star || $0.1.values.count < Self.fullCount($0.0) }.reduce(1) { $0 * $1.1.values.count }
    }

    private static func fullCount(_ key: String) -> Int {
        ["Month": 12, "Day": 31, "Weekday": 7, "Hour": 24, "Minute": 60][key]!
    }

    /// The plist fragment for the schedule.
    var launchdPlist: String? {
        guard let entries = launchdEntries() else { return nil }
        func dict(_ entry: [(String, Int)], indent: String) -> String {
            let body = entry.map { "\(indent)  <key>\($0.0)</key>\n\(indent)  <integer>\($0.1)</integer>" }.joined(separator: "\n")
            return entry.isEmpty ? "\(indent)<dict/>" : "\(indent)<dict>\n\(body)\n\(indent)</dict>"
        }
        let head = "<key>StartCalendarInterval</key>\n"
        if entries.count == 1 { return head + dict(entries[0], indent: "") }
        return head + "<array>\n" + entries.map { dict($0, indent: "  ") }.joined(separator: "\n") + "\n</array>"
    }

    /// Both day-of-month and weekday are restricted, where cron runs on either.
    var dayOrWeekday: Bool { !day.star && !weekday.star }
}

@MainActor @Observable
final class CronClockModel {
    var line: String
    /// The moment "next runs" count from (now, except in tests).
    var start: Date
    var calendar: Calendar

    init(settings: GarageSettings, start: Date = .now, calendar: Calendar = .current) {
        line = settings.line ?? "30 7 * * *"
        self.start = start
        self.calendar = calendar
    }

    var parsed: Result<CronSchedule, CronSchedule.ParseError> { CronSchedule.parse(line) }

    var schedule: CronSchedule? { try? parsed.get() }

    var nextRuns: [Date] { schedule?.runs(after: start, limit: 10, calendar: calendar) ?? [] }

    var readings: [String: Double] {
        guard let schedule else { return ["valid": 0] }
        let week = schedule.runs(after: start, limit: 20_000, until: start.addingTimeInterval(7 * 86_400), calendar: calendar)
        let weekdays = Set(week.map { calendar.component(.weekday, from: $0) })
        return [
            "valid": 1,
            "runs_per_week": Double(week.count),
            "weekdays": Double(weekdays.count),
            "hour": schedule.hour.values.count == 1 ? Double(schedule.hour.values.first!) : -1,
            "minute": schedule.minute.values.count == 1 ? Double(schedule.minute.values.first!) : -1,
            "launchd_entries": Double(schedule.launchdEntryCount),
            "uses_step": line.contains("/") ? 1 : 0,
        ]
    }
}
