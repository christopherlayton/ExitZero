import Foundation

/// Plain-English tips for the shell errors beginners hit most often (PLAN.md §2).
///
/// The Terminal tab still shows the shell's own message (learning to read those is part of the
/// skill); a tip appears underneath. Each tip is Markdown with inline code only. Messages look a
/// little different in each shell, e.g. Bash: `script.sh: line 3: foo: command not found`,
/// zsh: `script.zsh:3: command not found: foo`, so the patterns cover both.
enum ErrorExplainer {
    /// A tip for one line of stderr, if it's an error we know.
    static func explain(_ line: String, shell: ShellKind) -> String? {
        let text = line

        if let name = capture(#"(?:line \d+: |^)([^:\s]+): command not found"#, in: text)
            ?? capture(#"command not found: (\S+)"#, in: text) {
            return "The shell couldn't find a command called `\(name)`. Check the spelling (commands are "
                + "case-sensitive). If it's a script of your own, run it with a path, like `./\(name)`, "
                + "because the shell only looks for bare names in the folders listed in `$PATH`."
        }
        if text.contains("No such file or directory") {
            return "That file or folder doesn't exist where the shell looked. Check the name (spaces and "
                + "capitals count) and where you are: `pwd` prints the current folder and `ls` lists it."
        }
        if text.contains("Permission denied") {
            return "You don't have permission for that. To run a script as `./name`, it needs to be "
                + "executable first: `chmod +x name`."
        }
        if text.contains("Operation not permitted") {
            return "Exit Zero's sandbox stopped that: your code can only change files in its own "
                + "folder, and can't reach the network or the rest of your Mac."
        }
        if let token = capture(#"syntax error near unexpected token [`']([^']*)'"#, in: text) {
            return "Bash found `\(token)` where it didn't expect it. Look just before it: a missing `then`, "
                + "`do`, `;` or closing quote is the usual cause, or a `fi`/`done` without its `if`/`for`."
        }
        if text.contains("unexpected EOF while looking for matching") {
            return "A quote was opened and never closed, so the shell read to the end of the script looking "
                + "for its partner. Find the quote without a match."
        }
        if text.contains("syntax error: unexpected end of file") {
            return "Bash reached the end of the script while something was still open: an `if` without "
                + "`fi`, a `for` or `while` without `done`, a `{` without `}`, or an unclosed quote."
        }
        if text.contains("missing `]'") || text.contains("']' expected") {
            return "`[` is a command, and its last argument must be `]` with a space before it: "
                + "`[ \"$x\" = yes ]`, not `[ \"$x\" = yes]`."
        }
        if text.contains("unary operator expected") {
            return "A test got one value fewer than it needed. Usually a variable was empty and unquoted, "
                + "so `[ $x = yes ]` became `[ = yes ]`. Quote it: `[ \"$x\" = yes ]`."
        }
        if text.contains("binary operator expected") || text.contains("[: too many arguments") {
            return "A test got more words than it expected, often an unquoted variable holding spaces. "
                + "Quote the variable: `\"$name\"`."
        }
        if text.contains("bad substitution") {
            return shell == .bash3
                ? "Bash 3.2 doesn't understand that `${…}` form (case changes like `${x^^}` need Bash 4). "
                    + "Check the braces too."
                : "The shell couldn't read that `${…}`. Check the braces and the name inside them. "
                    + "(Forms like `${x^^}` need Bash 4 or later.)"
        }
        if text.contains("unbound variable") {
            return "`set -u` is on, and the script used a variable that was never set. Set it first, "
                + "or give a default: `${name:-default}`."
        }
        // Bash 3.2 says "integer expression expected"; Bash 5.3 says "integer expected".
        if text.contains("integer expression expected") || text.contains("integer expected") {
            return "`-eq`, `-lt`, `-gt` and friends compare whole numbers. One side wasn't a number: "
                + "maybe it was empty, had spaces, or was text. Use `=` to compare text."
        }
        if text.contains("no matches found") {
            return "In zsh, a pattern like `*.txt` that matches nothing is an error. (Bash would pass the "
                + "pattern on unchanged.) Check the pattern, or quote it if you meant the characters themselves."
        }
        if text.contains("parse error near") {
            return "zsh couldn't read the line near that point: look for a missing `then`, `do`, `;` or "
                + "closing quote just before it."
        }
        if text.contains("Not a directory") {
            return "That's a file, not a folder, so you can't `cd` into it or treat it as a folder."
        }
        if text.contains("Is a directory") {
            return "That's a folder, not a file. `ls` lists what's in a folder; `cd` goes into it."
        }
        if text.contains("Resource temporarily unavailable"), text.contains("fork") {
            return "Your code started too many processes at once and hit Exit Zero's limit. Look for a "
                + "function or loop that keeps starting copies of itself."
        }
        return nil
    }

    private static func capture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }
}
