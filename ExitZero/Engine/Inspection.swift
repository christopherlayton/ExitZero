import Foundation

/// The Inspection tab: ShellCheck's findings on Bash code, each with its SC code and a one-line
/// plain-English reason; for zsh code, which ShellCheck doesn't understand, just a syntax check
/// (`zsh -n`). Both run in the sandbox, reading the code from stdin; neither runs the code.
struct Inspection: Equatable, Sendable {
    struct Finding: Equatable, Sendable, Identifiable {
        enum Level: String, Sendable { case error, warning, info, style }
        let line: Int
        let column: Int
        let level: Level
        /// ShellCheck's code, e.g. 2086 (shown as SC2086). 0 for a zsh syntax error.
        let code: Int
        let message: String
        var id: String { "\(line):\(column):\(code)" }
        var plainReason: String? { ShellCheckReasons.reason(for: code) }
        var link: URL? { code > 0 ? URL(string: "https://www.shellcheck.net/wiki/SC\(code)") : nil }
    }

    let shell: ShellKind
    let findings: [Finding]
    /// Why the inspection couldn't run, if it couldn't (e.g. ShellCheck isn't installed).
    let problem: String?

    var isClean: Bool { problem == nil && findings.isEmpty }

    static let shellcheck = "/opt/homebrew/bin/shellcheck"

    /// The job that inspects `code` written for `shell`.
    static func job(code: String, shell: ShellKind) -> ShellJob {
        let command = shell == .zsh
            ? "/bin/zsh -n"
            : "[ -x \(shellcheck) ] || { echo 'ShellCheck isn'\\''t installed at \(shellcheck).' >&2; exit 3; }\n"
                + "\(shellcheck) --format=json1 --shell=bash --severity=style -\n"
        return ShellJob(shell: .bash, code: command + "\n", stdin: code, timeLimit: 10)
    }

    /// Reads the job's result.
    static func parse(_ result: ShellRunResult, shell: ShellKind) -> Inspection {
        if shell == .zsh {
            // zsh -n prints e.g. "zsh: parse error near `done'" (and the line: "zsh:4: …").
            let lines = result.stderr.split(separator: "\n").map(String.init)
            let findings = lines.map { line -> Finding in
                let number = line.split(separator: ":").dropFirst().first.flatMap { Int($0) } ?? 0
                let message = line.split(separator: ":", maxSplits: number > 0 ? 2 : 1).last.map {
                    $0.trimmingCharacters(in: .whitespaces) } ?? line
                return Finding(line: number, column: 0, level: .error, code: 0, message: message)
            }
            return Inspection(shell: shell, findings: findings, problem: nil)
        }
        guard result.exitCode != 3 else {
            return Inspection(shell: shell, findings: [], problem: result.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        struct Report: Decodable {
            struct Comment: Decodable { let line: Int; let column: Int; let level: String; let code: Int; let message: String }
            let comments: [Comment]
        }
        guard let report = try? JSONDecoder().decode(Report.self, from: Data(result.stdout.utf8)) else {
            return Inspection(shell: shell, findings: [], problem: "ShellCheck's report couldn't be read.")
        }
        return Inspection(shell: shell, findings: report.comments.map {
            Finding(line: $0.line, column: $0.column, level: Finding.Level(rawValue: $0.level) ?? .info,
                    code: $0.code, message: $0.message)
        }, problem: nil)
    }
}

/// One-line plain-English reasons for the ShellCheck warnings beginners meet most.
enum ShellCheckReasons {
    static let reasons: [Int: String] = [
        1009: "The shell couldn't read this part of the script, so nothing after it makes sense yet. Fix the first error first.",
        1072: "Something opened here (a quote, bracket or `if`) is never closed.",
        1073: "The shell couldn't read this part of the script. Look for a missing `then`, `do`, `fi` or `done`.",
        1083: "A `{` or `}` here is taken literally. Quote it, or check the braces match.",
        1091: "ShellCheck can't follow a `source`d file it can't see. Usually harmless here.",
        2002: "`cat file | cmd` can be just `cmd < file` or `cmd file`: one process fewer.",
        2004: "Inside `$(( ))` you don't need `$` before variable names.",
        2005: "`echo $(cmd)` is the same as just `cmd`.",
        2006: "Backticks are the old way to write `$(...)`, which nests and reads better.",
        2009: "`ps | grep` matches the grep itself. `pgrep` is made for this.",
        2010: "Don't filter `ls` output with grep; use a glob like `*.txt`.",
        2012: "`ls` output is meant for people, not scripts. Use a glob or `find`.",
        2015: "`a && b || c` isn't if/then/else: `c` also runs when `b` fails.",
        2016: "Single quotes stop `$` from expanding. Use double quotes if you want the value.",
        2034: "This variable is set but never used. A typo in a later name?",
        2035: "A glob starting with `*` can match a file named `-something`, which looks like an option. Use `./*`.",
        2045: "Looping over `ls` breaks on spaces and newlines in names. Loop over a glob: `for f in *`.",
        2046: "Unquoted `$(...)` is split into words and globbed. Quote it.",
        2053: "On the right of `==` in `[[ ]]`, an unquoted variable is a pattern. Quote it to compare text.",
        2068: "Unquoted `$@` splits arguments with spaces. Write `\"$@\"`.",
        2086: "An unquoted variable is split at spaces and its `*`s are expanded. Put it in double quotes.",
        2116: "`$(echo x)` is just `x`.",
        2128: "Using an array without an index gives only its first element. Use `\"${arr[@]}\"`.",
        2129: "Several `>> file` in a row can be one `{ …; } >> file`.",
        2145: "Mixing `$@` into a longer string behaves oddly. Use `$*` there, or separate arguments.",
        2148: "There's no shebang line, so it isn't clear which shell runs this. Start with `#!/usr/bin/env bash`.",
        2154: "This variable is used but never set in the script.",
        2155: "`local x=$(cmd)` hides whether `cmd` failed. Declare first, then assign.",
        2162: "`read` without `-r` treats backslashes as escapes. Use `read -r`.",
        2164: "If `cd` fails, the script carries on in the wrong folder. Add `|| exit`.",
        2181: "Test the command directly (`if cmd; then`) instead of checking `$?` afterwards.",
        2207: "Splitting command output into an array this way breaks on spaces. Use `mapfile` or `read -a`.",
        2230: "`which` isn't standard; `command -v` is.",
    ]

    static func reason(for code: Int) -> String? { reasons[code] }
}
