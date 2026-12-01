import AppKit
import SwiftUI

/// A small tokenizer for colouring Bash and zsh. It doesn't parse the shell; it finds the
/// pieces worth colouring: comments, quoted strings, `$` expansions, keywords, builtins,
/// numbers and the operators that join commands (pipes, `&&`, `||`, `;`, redirections).
/// Ranges are UTF-16 (`NSRange`), ready for AppKit.
enum ShellSyntax {
    enum Kind: Sendable, CaseIterable {
        case comment, string, variable, keyword, builtin, number, `operator`
    }

    struct Token: Hashable, Sendable {
        let kind: Kind
        let range: NSRange
    }

    static let keywords: Set<String> = [
        "if", "then", "else", "elif", "fi", "for", "in", "while", "until", "do", "done", "case", "esac",
        "function", "select", "time", "repeat", "foreach", "end", "coproc",
    ]
    static let builtins: Set<String> = [
        "echo", "printf", "cd", "pwd", "read", "export", "local", "return", "exit", "set", "unset", "shift",
        "source", "test", "trap", "alias", "unalias", "declare", "typeset", "readonly", "let", "eval", "exec",
        "true", "false", "type", "command", "builtin", "getopts", "wait", "jobs", "kill", "umask", "ulimit",
        "setopt", "unsetopt", "autoload", "print", "shopt", "mapfile", "readarray", "printenv",
    ]

    static func tokens(in code: String) -> [Token] {
        let s = Array(code.utf16)
        var tokens: [Token] = []
        var i = 0
        /// True at the start of a command, where a word is a command name (or keyword).
        var commandPosition = true

        func add(_ kind: Kind, _ start: Int, _ end: Int) {
            if end > start { tokens.append(Token(kind: kind, range: NSRange(location: start, length: end - start))) }
        }
        func at(_ j: Int) -> UInt16 { j >= 0 && j < s.count ? s[j] : 0 }

        /// A `$` expansion starting at `start`; returns where it ends.
        func scanDollar(_ start: Int) -> Int {
            var j = start + 1
            switch at(j) {
            case ch("{"):
                var depth = 1; j += 1
                while j < s.count, depth > 0 {
                    if s[j] == ch("{") { depth += 1 } else if s[j] == ch("}") { depth -= 1 }
                    j += 1
                }
                return j
            case ch("("):
                // $( … ) and $(( … )): colour just the opener; the inside is coloured as code.
                return at(j + 1) == ch("(") ? j + 2 : j + 1
            case _ where isNameStart(at(j)):
                while j < s.count, isNamePart(s[j]) { j += 1 }
                return j
            case _ where isDigit(at(j)) || "@*#?$!-_".utf16.contains(at(j)):
                return j + 1
            default:
                return start + 1
            }
        }

        while i < s.count {
            let c = s[i]
            switch c {
            case ch("#") where i == 0 || isSpace(at(i - 1)) || at(i - 1) == ch("\n") || at(i - 1) == ch(";"):
                let start = i
                while i < s.count, s[i] != ch("\n") { i += 1 }
                add(.comment, start, i)

            case ch("'"):
                let start = i
                i += 1
                while i < s.count, s[i] != ch("'") { i += 1 }
                i = min(i + 1, s.count)
                add(.string, start, i)
                commandPosition = false

            case ch("\""):
                // A double-quoted string, with $ expansions inside it coloured as variables.
                var start = i
                i += 1
                while i < s.count, s[i] != ch("\"") {
                    if s[i] == ch("\\") { i += 2; continue }
                    if s[i] == ch("$"), at(i + 1) != ch("\""), at(i + 1) != ch(" ") {
                        add(.string, start, i)
                        let end = scanDollar(i)
                        add(.variable, i, end)
                        i = end
                        start = i
                        continue
                    }
                    i += 1
                }
                i = min(i + 1, s.count)
                add(.string, start, i)
                commandPosition = false

            case ch("$"):
                let end = scanDollar(i)
                add(.variable, i, end)
                commandPosition = at(end - 1) == ch("(")
                i = end

            case ch("\\"):
                i += 2

            case ch("|"), ch("&"), ch(";"):
                let start = i
                while i < s.count, s[i] == c { i += 1 }
                if c == ch("&"), at(i) == ch(">") { i += 1 }
                add(.operator, start, i)
                commandPosition = true

            case ch(">"), ch("<"):
                let start = i
                // A file descriptor number right before it belongs to the redirection: 2>
                let begin = (start > 0 && isDigit(at(start - 1)) && (start < 2 || !isNamePart(at(start - 2)))) ? start - 1 : start
                if begin < start, let last = tokens.last, last.range.location == begin { tokens.removeLast() }
                i += 1
                if at(i) == c { i += 1 }
                if at(i) == ch("&") { i += 1; while isDigit(at(i)) || at(i) == ch("-") { i += 1 } }
                add(.operator, begin, i)

            case ch("\n"):
                commandPosition = true
                i += 1

            case ch("("), ch(")"), ch("{"), ch("}"):
                commandPosition = c == ch("(") || c == ch("{")
                i += 1

            case _ where isDigit(c) && (i == 0 || !isNamePart(at(i - 1))):
                let start = i
                while i < s.count, isDigit(s[i]) { i += 1 }
                if !isNamePart(at(i)), at(i) != ch(".") { add(.number, start, i) }
                commandPosition = false

            case _ where isWordStart(c):
                let start = i
                while i < s.count, isWordPart(s[i]) { i += 1 }
                let word = String(utf16CodeUnits: Array(s[start..<i]), count: i - start)
                if keywords.contains(word), commandPosition || word == "in" || word == "do" || word == "then" {
                    add(.keyword, start, i)
                    commandPosition = !["in", "function"].contains(word)
                } else if commandPosition, builtins.contains(word) {
                    add(.builtin, start, i)
                    commandPosition = false
                } else if commandPosition, at(i) == ch("=") {
                    commandPosition = true   // an assignment before a command: name=value cmd
                } else {
                    commandPosition = false
                }

            default:
                i += 1
            }
        }
        return tokens
    }

    // MARK: Scanning helpers

    private static func ch(_ c: Unicode.Scalar) -> UInt16 { UInt16(c.value) }
    private static func isDigit(_ c: UInt16) -> Bool { c >= ch("0") && c <= ch("9") }
    private static func isSpace(_ c: UInt16) -> Bool { c == ch(" ") || c == ch("\t") }
    private static func isLetter(_ c: UInt16) -> Bool {
        (c >= ch("a") && c <= ch("z")) || (c >= ch("A") && c <= ch("Z")) || c > 127
    }
    private static func isNameStart(_ c: UInt16) -> Bool { isLetter(c) || c == ch("_") }
    private static func isNamePart(_ c: UInt16) -> Bool { isNameStart(c) || isDigit(c) }
    private static func isWordStart(_ c: UInt16) -> Bool { isLetter(c) || c == ch("_") || c == ch("[") || c == ch("]") }
    private static func isWordPart(_ c: UInt16) -> Bool {
        isNamePart(c) || c == ch("-") || c == ch(".") || c == ch("/") || c == ch("[") || c == ch("]")
    }
}

// MARK: - Colours

extension ShellSyntax.Kind {
    var color: Color {
        switch self {
        case .comment: Color(red: 0.52, green: 0.56, blue: 0.56)
        case .string: Color(red: 0.98, green: 0.70, blue: 0.45)
        case .variable: Color(red: 0.55, green: 0.85, blue: 1.00)
        case .keyword: Color(red: 1.00, green: 0.50, blue: 0.62)
        case .builtin: Theme.accent
        case .number: Color(red: 0.80, green: 0.66, blue: 1.00)
        case .operator: Theme.gold
        }
    }

    var nsColor: NSColor { NSColor(color) }
}

extension ShellSyntax {
    /// Read-only highlighted code for SwiftUI `Text` (lesson code blocks, the solution).
    static func attributed(_ code: String) -> AttributedString {
        var result = AttributedString(code)
        result.foregroundColor = Theme.codeText
        for token in tokens(in: code) {
            guard let range = Range(token.range, in: result) else { continue }
            result[range].foregroundColor = token.kind.color
        }
        return result
    }
}
