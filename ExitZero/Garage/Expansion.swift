import Foundation

/// How Bash turns one simple command line into the list of arguments a command receives, one
/// stage at a time, for the Expansion Engine. The stages are Bash's own, in Bash's order:
///
/// 1. brace expansion          `photo{1..3}.jpg` → three words
/// 2. tilde, parameter and arithmetic expansion, left to right
///                             `~`, `$trip`, `${trip}`, `${#trip}`, `${trip:-x}`, `$((n + 1))`
/// 3. word splitting           unquoted expansion results split at spaces, tabs and newlines
/// 4. pathname expansion       unquoted `*`, `?`, `[…]` matched against the folder's files
/// 5. quote removal            the quotes the shell used are taken away
///
/// It covers a teaching subset and says so when a line goes beyond it (command substitution,
/// pipes and redirections, nested braces, other `${…}` forms, `$@`): the tool then shows
/// what it can and the real Bash answer instead. Tests compare it with real Bash, run in the
/// sandbox, on many lines.
enum Expansion {
    enum Quote: Equatable { case none, single, double, escaped }

    /// A piece of a word on its way through the stages.
    struct Seg: Equatable {
        var text: String
        var quote: Quote
        /// Came from an expansion (so splitting and globbing apply if it's unquoted).
        var expanded = false
    }

    typealias Word = [Seg]

    struct Stage: Identifiable, Equatable {
        let id: Int
        let title: String
        let detail: String
        /// The words after this stage, shown with their quotes until quote removal.
        let words: [String]
        /// Whether this stage changed anything.
        let changed: Bool
    }

    struct Result: Equatable {
        var stages: [Stage]
        /// The final arguments, the command name first.
        var argv: [String]
        /// Set when the line uses something the engine doesn't model.
        var unsupported: String?
        var braceWords = 0
        var splitHappened = false
        var globMatched = false
        var globUnmatched = false
    }

    struct Context {
        var variables: [String: String] = [:]
        /// Paths in the current folder, relative (`2019`, `2019/notes.txt`). Folders may end in `/`.
        var files: [String] = []
        var home = "/Users/mags"
    }

    struct Unsupported: Error { let why: String }

    // MARK: - The pipeline

    static func expand(_ line: String, context: Context) -> Result {
        var result = Result(stages: [], argv: [])
        let words: [Word]
        do {
            words = try tokenize(line)
        } catch let error as Unsupported {
            result.unsupported = error.why
            return result
        } catch {
            result.unsupported = "\(error)"
            return result
        }
        var stageID = 0
        func record(_ title: String, _ detail: String, _ words: [Word], previous: [Word]?) {
            let shown = words.map(display)
            result.stages.append(Stage(id: stageID, title: title, detail: detail, words: shown,
                                       changed: previous.map { $0.map(display) != shown } ?? false))
            stageID += 1
        }
        record("Your line", "The shell splits the line into words at unquoted spaces.", words, previous: nil)
        do {
            let braced = try words.flatMap(braceExpand)
            result.braceWords = braced.count - words.count
            record("1. Brace expansion", "`{a,b}` and `{1..3}` become several words. Quoted braces are left alone.",
                   braced, previous: words)

            let expanded = try braced.map { try expandWord($0, context: context) }
            record("2. Tilde, variables and arithmetic", "`~` becomes your home folder; `$name` its value; `$((…))` the sum.",
                   expanded, previous: braced)

            let split = expanded.flatMap(splitWord)
            result.splitHappened = split.count != expanded.count || zip(split, expanded).contains { display($0) != display($1) }
            record("3. Word splitting", "Unquoted expansion results are cut at spaces, tabs and newlines. Quoted ones aren't.",
                   split, previous: expanded)

            var globbed: [Word] = []
            for word in split {
                let (words, matched, unmatched) = glob(word, files: context.files)
                globbed += words
                if matched { result.globMatched = true }
                if unmatched { result.globUnmatched = true }
            }
            record("4. Pathname expansion", "Unquoted `*`, `?` and `[…]` are matched against file names, sorted. "
                   + "In Bash a pattern that matches nothing is left as it is.", globbed, previous: split)

            let final = globbed.map { $0.map(\.text).joined() }
            result.stages.append(Stage(id: stageID, title: "5. Quote removal", detail: "The quotes have done their job and are removed.",
                                       words: final, changed: globbed.map(display) != final))
            result.argv = final
        } catch let error as Unsupported {
            result.unsupported = error.why
        } catch {
            result.unsupported = "\(error)"
        }
        return result
    }

    /// A word as it looks at an early stage: quoted parts keep their quotes.
    static func display(_ word: Word) -> String {
        var out = ""
        var i = 0
        while i < word.count {
            let seg = word[i]
            switch seg.quote {
            case .none: out += seg.text; i += 1
            case .escaped: out += "\\" + seg.text; i += 1
            case .single, .double:
                var text = seg.text
                var j = i + 1
                while j < word.count, word[j].quote == seg.quote { text += word[j].text; j += 1 }
                out += seg.quote == .single ? "'\(text)'" : "\"\(text)\""
                i = j
            }
        }
        return out
    }

    // MARK: - Tokenizing

    /// Splits a line into words of quoted and unquoted pieces. `$…` stays as text inside
    /// unquoted and double-quoted pieces; stage 2 expands it.
    static func tokenize(_ line: String) throws -> [Word] {
        var words: [Word] = []
        var current: Word = []
        var inWord = false
        let chars = Array(line)
        var i = 0
        func add(_ text: String, _ quote: Quote) {
            if let last = current.last, last.quote == quote, quote != .escaped, !last.expanded {
                current[current.count - 1].text += text
            } else {
                current.append(Seg(text: text, quote: quote))
            }
        }
        while i < chars.count {
            let c = chars[i]
            switch c {
            case " ", "\t":
                if inWord { words.append(current); current = []; inWord = false }
                i += 1
            case "'":
                inWord = true
                var j = i + 1
                var text = ""
                while j < chars.count, chars[j] != "'" { text.append(chars[j]); j += 1 }
                guard j < chars.count else { throw Unsupported(why: "There's a ' quote with no closing '.") }
                current.append(Seg(text: text, quote: .single))
                i = j + 1
            case "\"":
                inWord = true
                var j = i + 1
                var text = ""
                while j < chars.count, chars[j] != "\"" {
                    if chars[j] == "\\", j + 1 < chars.count, "$`\"\\".contains(chars[j + 1]) {
                        text.append(chars[j + 1]); j += 2; continue
                    }
                    if chars[j] == "`" { throw Unsupported(why: "Command substitution (backticks) isn't simulated here.") }
                    text.append(chars[j]); j += 1
                }
                guard j < chars.count else { throw Unsupported(why: "There's a \" quote with no closing \".") }
                current.append(Seg(text: text, quote: .double))
                i = j + 1
            case "\\":
                inWord = true
                guard i + 1 < chars.count else { throw Unsupported(why: "A backslash at the very end continues the line.") }
                current.append(Seg(text: String(chars[i + 1]), quote: .escaped))
                i += 2
            case "$" where i + 1 < chars.count && chars[i + 1] == "(":
                // $(( … )) (or $( … ), refused below): keep it whole, brackets and all.
                inWord = true
                var depth = 0, j = i + 1
                repeat {
                    if chars[j] == "(" { depth += 1 } else if chars[j] == ")" { depth -= 1 }
                    j += 1
                } while j < chars.count && depth > 0
                guard depth == 0 else { throw Unsupported(why: "A `$(` has no matching `)`.") }
                add(String(chars[i..<j]), .none)
                i = j
            case "|", "&", ";", "<", ">", "(", ")":
                throw Unsupported(why: "The Expansion Engine looks at one simple command: no pipes, redirections, `;`, `&` or brackets.")
            case "`":
                throw Unsupported(why: "Command substitution (backticks) isn't simulated here.")
            default:
                inWord = true
                add(String(c), .none)
                i += 1
            }
        }
        if inWord { words.append(current) }
        for word in words {
            for seg in word where seg.quote != .single && (seg.text.contains("$(") && !seg.text.contains("$((")) {
                throw Unsupported(why: "Command substitution `$(…)` runs another command; ask Bash to see its result.")
            }
        }
        return words
    }

    // MARK: - 1. Brace expansion

    static func braceExpand(_ word: Word) throws -> [Word] {
        // Find the first unquoted segment with a top-level {…} that expands.
        for (index, seg) in word.enumerated() where seg.quote == .none {
            let chars = Array(seg.text)
            var open: Int?
            for (k, c) in chars.enumerated() {
                if c == "{", k == 0 || chars[k - 1] != "$" { open = k }
                if c == "}", let start = open {
                    let inner = String(chars[(start + 1)..<k])
                    if inner.contains("{") { throw Unsupported(why: "Nested braces aren't simulated here.") }
                    guard let items = braceItems(inner) else { open = nil; continue }
                    let prefix = String(chars[..<start]), suffix = String(chars[(k + 1)...])
                    var results: [Word] = []
                    for item in items {
                        var copy = word
                        copy[index].text = prefix + item + suffix
                        results += try braceExpand(copy)
                    }
                    return results
                }
            }
        }
        return [word]
    }

    /// The items a brace body stands for, or nil if it isn't a brace expansion (no comma, no
    /// valid `..` sequence): Bash then leaves it as it is.
    static func braceItems(_ inner: String) -> [String]? {
        if inner.contains(",") { return inner.split(separator: ",", omittingEmptySubsequences: false).map(String.init) }
        let parts = inner.components(separatedBy: "..")
        guard parts.count == 2 || parts.count == 3 else { return nil }
        let step = parts.count == 3 ? Int(parts[2]).map(abs) ?? 0 : 1
        guard step != 0 else { return nil }
        if let a = Int(parts[0]), let b = Int(parts[1]) {
            let width = [parts[0], parts[1]].contains { $0.hasPrefix("0") && $0.count > 1 || $0.hasPrefix("-0") }
                ? max(parts[0].count, parts[1].count) : 0
            let values = a <= b ? Array(stride(from: a, through: b, by: step)) : Array(stride(from: a, through: b, by: -step))
            return values.map { width > 0 ? pad($0, width) : String($0) }
        }
        if parts[0].count == 1, parts[1].count == 1, let a = parts[0].unicodeScalars.first, let b = parts[1].unicodeScalars.first,
           a.isASCII, b.isASCII, CharacterSet.letters.contains(a), CharacterSet.letters.contains(b) {
            let (x, y) = (Int(a.value), Int(b.value))
            let values = x <= y ? Array(stride(from: x, through: y, by: step)) : Array(stride(from: x, through: y, by: -step))
            return values.compactMap { Unicode.Scalar(UInt32($0)).map { String(Character($0)) } }
        }
        return nil
    }

    private static func pad(_ n: Int, _ width: Int) -> String {
        let digits = String(abs(n))
        let zeros = String(repeating: "0", count: max(0, width - digits.count - (n < 0 ? 1 : 0)))
        return (n < 0 ? "-" : "") + zeros + digits
    }

    // MARK: - 2. Tilde, parameter and arithmetic expansion

    static func expandWord(_ word: Word, context: Context) throws -> Word {
        var out: Word = []
        for (index, seg) in word.enumerated() {
            switch seg.quote {
            case .single, .escaped:
                out.append(seg)
            case .none, .double:
                var text = seg.text
                if index == 0, seg.quote == .none, text.hasPrefix("~") {
                    let rest = text.dropFirst()
                    if rest.isEmpty || rest.hasPrefix("/") {
                        out.append(Seg(text: context.home, quote: .none, expanded: true))
                        text = String(rest)
                    } else {
                        throw Unsupported(why: "`~name` (another user's home) isn't simulated here.")
                    }
                }
                let segs = try expandDollars(text, quote: seg.quote, context: context)
                // "" (or a quoted empty expansion) still makes an argument: keep a quoted empty piece.
                if segs.isEmpty, seg.quote == .double { out.append(Seg(text: "", quote: .double)) } else { out += segs }
            }
        }
        return out
    }

    /// Splits text at `$…` expansions, replacing each with its value.
    static func expandDollars(_ text: String, quote: Quote, context: Context) throws -> [Seg] {
        let chars = Array(text)
        var segs: [Seg] = []
        var plain = ""
        var i = 0
        func flushPlain() { if !plain.isEmpty { segs.append(Seg(text: plain, quote: quote)); plain = "" } }
        func value(_ v: String) { flushPlain(); segs.append(Seg(text: v, quote: quote, expanded: true)) }
        while i < chars.count {
            guard chars[i] == "$", i + 1 < chars.count else { plain.append(chars[i]); i += 1; continue }
            let next = chars[i + 1]
            if next == "(", i + 2 < chars.count, chars[i + 2] == "(" {
                // $(( expression ))
                var depth = 2, j = i + 3
                while j < chars.count, depth > 0 {
                    if chars[j] == "(" { depth += 1 } else if chars[j] == ")" { depth -= 1 }
                    j += 1
                }
                guard depth == 0 else { throw Unsupported(why: "A `$((` has no matching `))`.") }
                let expr = String(chars[(i + 3)..<(j - 2)])
                value(String(try Arithmetic.evaluate(expr, variables: context.variables)))
                i = j
            } else if next == "{" {
                guard let close = chars[(i + 2)...].firstIndex(of: "}") else { throw Unsupported(why: "A `${` has no closing `}`.") }
                let body = String(chars[(i + 2)..<close])
                value(try braceParameter(body, context: context))
                i = close + 1
            } else if next.isLetter || next == "_" {
                var j = i + 1
                while j < chars.count, chars[j].isLetter || chars[j].isNumber || chars[j] == "_" { j += 1 }
                value(context.variables[String(chars[(i + 1)..<j])] ?? "")
                i = j
            } else if next.isNumber || "@*#?$!-".contains(next) {
                throw Unsupported(why: "Special parameters like `$\(next)` aren't simulated here.")
            } else {
                plain.append("$"); i += 1
            }
        }
        flushPlain()
        return segs
    }

    static func braceParameter(_ body: String, context: Context) throws -> String {
        if body.hasPrefix("#") {
            let name = String(body.dropFirst())
            guard isName(name) else { throw Unsupported(why: "Only `${#name}` is simulated among the `${#…}` forms.") }
            return String((context.variables[name] ?? "").count)
        }
        if isName(body) { return context.variables[body] ?? "" }
        for op in [":-", "-"] {
            if let r = body.range(of: op), isName(String(body[..<r.lowerBound])) {
                let name = String(body[..<r.lowerBound]), word = String(body[r.upperBound...])
                let value = context.variables[name]
                if op == ":-" { return (value ?? "").isEmpty ? word : value! }
                return value ?? word
            }
        }
        throw Unsupported(why: "The `${\(body)}` form isn't simulated here; ask Bash.")
    }

    private static func isName(_ s: String) -> Bool {
        guard let first = s.first, first.isLetter || first == "_" else { return false }
        return s.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    // MARK: - 3. Word splitting

    static func splitWord(_ word: Word) -> [Word] {
        var fields: [Word] = []
        var current: Word = []
        var hasContent = false   // the field has something (even an empty quoted string)
        for seg in word {
            if seg.quote == .none, seg.expanded {
                var piece = ""
                for c in seg.text {
                    if c == " " || c == "\t" || c == "\n" {
                        if !piece.isEmpty { current.append(Seg(text: piece, quote: .none, expanded: true)); hasContent = true; piece = "" }
                        if hasContent { fields.append(current); current = []; hasContent = false }
                    } else {
                        piece.append(c)
                    }
                }
                if !piece.isEmpty { current.append(Seg(text: piece, quote: .none, expanded: true)); hasContent = true }
            } else {
                current.append(seg)
                hasContent = true
            }
        }
        if hasContent { fields.append(current) }
        return fields
    }

    // MARK: - 4. Pathname expansion

    /// Matches a word's unquoted wildcards against the files. Returns the words, and whether a
    /// pattern matched or failed to match.
    static func glob(_ word: Word, files: [String]) -> ([Word], Bool, Bool) {
        let hasWildcard = word.contains { $0.quote == .none && $0.text.contains(where: { "*?[".contains($0) }) }
        guard hasWildcard else { return ([word], false, false) }
        var pattern = "^"
        for seg in word {
            if seg.quote == .none {
                var chars = Array(seg.text)[...]
                while let c = chars.popFirst() {
                    switch c {
                    case "*": pattern += "[^/]*"
                    case "?": pattern += "[^/]"
                    case "[":
                        if let close = chars.firstIndex(of: "]") {
                            var cls = String(chars[chars.startIndex..<close])
                            if cls.hasPrefix("!") || cls.hasPrefix("^") { cls = "^" + cls.dropFirst() }
                            pattern += "[" + cls.replacingOccurrences(of: "\\", with: "\\\\") + "]"
                            chars = chars[(close + 1)...]
                        } else {
                            pattern += "\\["
                        }
                    default: pattern += NSRegularExpression.escapedPattern(for: String(c))
                    }
                }
            } else {
                pattern += NSRegularExpression.escapedPattern(for: seg.text)
            }
        }
        pattern += "$"
        let raw = word.map(\.text).joined()
        let components = raw.split(separator: "/", omittingEmptySubsequences: false)
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return ([word], false, true) }
        let candidates = files.map { $0.hasSuffix("/") ? String($0.dropLast()) : $0 }
        let matches = candidates.filter { path in
            let parts = path.split(separator: "/")
            guard parts.count == components.count else { return false }
            // A leading dot must be matched by a dot written in the pattern.
            for (part, patternPart) in zip(parts, components) where part.hasPrefix(".") && !patternPart.hasPrefix(".") {
                return false
            }
            return regex.firstMatch(in: path, range: NSRange(path.startIndex..., in: path)) != nil
        }.sorted(by: bashOrder)
        guard !matches.isEmpty else { return ([word], false, true) }
        return (matches.map { [Seg(text: $0, quote: .none, expanded: true)] }, true, false)
    }

    /// The order Bash sorts glob results in, in the `en_US.UTF-8` locale the sandbox uses: the
    /// locale's collation (`_x 1 a B c Z`), not byte order (`B Z _x a c`). Checked against
    /// real Bash and zsh on 2026-12-01.
    static func bashOrder(_ a: String, _ b: String) -> Bool {
        a.compare(b, locale: Locale(identifier: "en_US")) == .orderedAscending
    }
}

// MARK: - Arithmetic

/// Integer arithmetic for `$((…))`: + - * / % with brackets, unary minus, numbers and variable
/// names (an unset or non-numeric variable counts as 0, as in Bash).
enum Arithmetic {
    static func evaluate(_ text: String, variables: [String: String]) throws -> Int {
        var parser = Parser(chars: Array(text), variables: variables)
        let value = try parser.expression()
        parser.skipSpace()
        guard parser.i == parser.chars.count else { throw Expansion.Unsupported(why: "`$((\(text)))` uses more than + - * / % and brackets.") }
        return value
    }

    private struct Parser {
        let chars: [Character]
        let variables: [String: String]
        var i = 0

        init(chars: [Character], variables: [String: String]) {
            self.chars = chars
            self.variables = variables
        }

        mutating func skipSpace() { while i < chars.count, chars[i] == " " { i += 1 } }

        mutating func expression() throws -> Int {
            var value = try term()
            while true {
                skipSpace()
                guard i < chars.count, chars[i] == "+" || chars[i] == "-" else { return value }
                let op = chars[i]; i += 1
                let rhs = try term()
                value = op == "+" ? value &+ rhs : value &- rhs
            }
        }

        mutating func term() throws -> Int {
            var value = try factor()
            while true {
                skipSpace()
                guard i < chars.count, "*/%".contains(chars[i]) else { return value }
                let op = chars[i]; i += 1
                let rhs = try factor()
                if op == "*" { value = value &* rhs } else {
                    guard rhs != 0 else { throw Expansion.Unsupported(why: "Division by zero (Bash stops with an error).") }
                    value = op == "/" ? value / rhs : value % rhs
                }
            }
        }

        mutating func factor() throws -> Int {
            skipSpace()
            guard i < chars.count else { throw Expansion.Unsupported(why: "An arithmetic expression ends too soon.") }
            if chars[i] == "-" { i += 1; return -(try factor()) }
            if chars[i] == "+" { i += 1; return try factor() }
            if chars[i] == "(" {
                i += 1
                let value = try expression()
                skipSpace()
                guard i < chars.count, chars[i] == ")" else { throw Expansion.Unsupported(why: "A bracket isn't closed.") }
                i += 1
                return value
            }
            if chars[i] == "$" { i += 1 }
            if chars[i].isNumber {
                var j = i
                while j < chars.count, chars[j].isNumber { j += 1 }
                defer { i = j }
                guard let n = Int(String(chars[i..<j])) else { throw Expansion.Unsupported(why: "A number is too big.") }
                if chars[i] == "0", j - i > 1 { throw Expansion.Unsupported(why: "Numbers starting with 0 are octal in Bash; not simulated here.") }
                return n
            }
            if chars[i].isLetter || chars[i] == "_" {
                var j = i
                while j < chars.count, chars[j].isLetter || chars[j].isNumber || chars[j] == "_" { j += 1 }
                let name = String(chars[i..<j]); i = j
                return Int((variables[name] ?? "").trimmingCharacters(in: .whitespaces)) ?? 0
            }
            throw Expansion.Unsupported(why: "`\(chars[i])` isn't simulated in arithmetic here.")
        }
    }
}

// MARK: - Asking the real Bash

extension Expansion {
    /// A Bash script that sets up the same folder and variables, then prints the shell's own
    /// home folder and the arguments the line really produces, each followed by \u{1F}. Run it
    /// through the sandbox and compare. (In the sandbox HOME is a made-up folder; assigning HOME
    /// in the script didn't change what Bash 5.3 gave `~`, so `parseBashOutput` swaps the
    /// sandbox's home for the tool's instead.)
    static func bashScript(_ line: String, context: Context) -> String {
        func quoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        var script = ""
        for path in context.files {
            if path.hasSuffix("/") {
                script += "mkdir -p \(quoted(String(path.dropLast())))\n"
            } else {
                let folder = (path as NSString).deletingLastPathComponent
                if !folder.isEmpty { script += "mkdir -p \(quoted(folder))\n" }
                script += "touch \(quoted(path))\n"
            }
        }
        for (name, value) in context.variables.sorted(by: { $0.key < $1.key }) {
            script += "\(name)=\(quoted(value))\n"
        }
        script += "__ez_args() { for __ez_a in \"$@\"; do printf '%s\\037' \"$__ez_a\"; done; }\n"
        script += "printf '%s\\037' \"$HOME\"\n"
        script += "__ez_args \(line)\n"
        return script
    }

    /// The arguments in the output of `bashScript`, with the sandbox's home folder shown as
    /// `home` (what the tool calls it).
    static func parseBashOutput(_ stdout: String, home: String) -> [String] {
        var parts = stdout.components(separatedBy: "\u{1F}")
        if parts.last == "" { parts.removeLast() }
        guard !parts.isEmpty else { return [] }
        let sandboxHome = parts.removeFirst()
        return parts.map { $0.hasPrefix(sandboxHome) ? home + $0.dropFirst(sandboxHome.count) : $0 }
    }
}
