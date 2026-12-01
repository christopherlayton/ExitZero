import Foundation

/// The kinds of level in the plan (PLAN.md §1, "Level types").
///
/// - Script, Breakdown and Finder Translate levels are played in the editor and checked by
///   `check.zsh`. A Breakdown level's starter is a broken script to fix; a Finder Translate level
///   shows a Finder action (drawn as cards) to do with a command instead.
/// - Terminal levels are typed one command at a time at a sandboxed prompt (Step 7).
/// - Briefing and Predict levels are quizzes (the `quiz` list); they need no script files.
/// - Garage levels have an interactive tool and goals, then a "now do it in the shell" hand-off.
/// - Long Haul levels are one script in steps (the `steps` list): check.zsh marks which checks
///   belong to each step with `step n`, and each step opens when the one before passes.
enum LevelType: String, Sendable, Codable, CaseIterable {
    case briefing, script, terminal, predict, breakdown
    case finderTranslate = "finder_translate"
    case garage
    case longHaul = "long_haul"

    var displayName: String {
        switch self {
        case .briefing: "Briefing"
        case .script: "Script"
        case .terminal: "Terminal"
        case .predict: "Predict"
        case .breakdown: "Breakdown"
        case .finderTranslate: "Finder Translate"
        case .garage: "Garage"
        case .longHaul: "Long Haul"
        }
    }

    var symbol: String {
        switch self {
        case .briefing: "book.pages"
        case .script: "chevron.left.forwardslash.chevron.right"
        case .terminal: "terminal"
        case .predict: "questionmark.bubble"
        case .breakdown: "wrench.and.screwdriver"
        case .finderTranslate: "folder"
        case .garage: "gearshape.2"
        case .longHaul: "flag.checkered"
        }
    }

    /// Played as multiple-choice questions rather than in the editor.
    var isQuiz: Bool { self == .briefing || self == .predict }
}

/// The shell a level runs in: `"shell"` in level.json.
enum ShellKind: String, Sendable, Codable, CaseIterable {
    /// Homebrew Bash 5, the default for scripts.
    case bash
    /// macOS's own `/bin/bash` 3.2, for portability lessons.
    case bash3
    /// `/bin/zsh` 5.9, the Mac's interactive shell.
    case zsh

    var displayName: String {
        switch self {
        case .bash: "Bash 5"
        case .bash3: "Bash 3.2"
        case .zsh: "zsh"
        }
    }

    /// The extension of a level's code files: starter.sh / starter.zsh, solution.sh / …
    var fileExtension: String { self == .zsh ? "zsh" : "sh" }

    /// Where this Mac keeps the shell (checked 2026-11-30, PLAN.md §5). Settings can choose
    /// another (`Preferences.customShellPath`).
    var defaultPath: String {
        switch self {
        case .bash: "/opt/homebrew/bin/bash"
        case .bash3: "/bin/bash"
        case .zsh: "/bin/zsh"
        }
    }
}

/// One step of a Long Haul level, e.g. "Parse the arguments" or "Dry run".
struct LongHaulStep: Hashable, Sendable, Decodable {
    let title: String
    /// One line on what this step asks for, shown in the step bar.
    let summary: String?
}

/// One level, loaded by `ContentLibrary` from a folder under its leg:
///
///     level.json     id, title, summary, type, shell, miles, par, hints, unlocks, time_limit,
///                    quiz, steps, args, stdin, portable, shellcheck_allow, glovebox
///     lesson.md      briefing text (Markdown)
///     starter.sh     what the editor starts with (.zsh for zsh levels)
///     solution.sh    reference answer
///     check.zsh      checks, using the helpers in Shell/checks.zsh
///     setup.sh       optional: runs silently in the sandbox first (always Bash 5)
///     files/         optional fixture tree copied into the sandbox's work folder
///
/// - `args` and `stdin` are what the learner's own Run uses (checks can run the script again
///   with others, see `run_script`).
/// - `portable: true` means the solution must also pass under Bash 3.2 (the validator checks).
/// - `shellcheck_allow` lists ShellCheck codes the solution may trigger (e.g. "SC2086").
/// - `"files": "glovebox"` runs the level in a fresh copy of the whole glovebox drive (no files/
///   folder needed); `glovebox: true` means the level's own `files/` is a subset of the drive and
///   must match it exactly.
/// - `"data_bank": ["x.csv"]` lists data-bank files the level keeps a copy of in `files/`; the
///   validator and a test check the copies match `Content/data-bank/`.
/// - Briefing and Predict levels have a `quiz` list instead of script files.
/// - Garage levels have a `garage` object (tool, settings, goals); their script files are the
///   "now do it in the shell" hand-off.
struct Level: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let summary: String
    let type: LevelType
    var shell: ShellKind = .bash
    /// Miles (XP) for the first clear.
    let miles: Int
    /// Checks at or under this count earn the third star.
    let par: Int
    let hints: [String]
    /// Level ids this one unlocks. `nil` means "the next level in the leg".
    let unlocks: [String]?
    var timeLimit: Double = 10
    /// The questions, for Briefing and Predict levels.
    var quiz: [QuizQuestion]? = nil
    /// The steps, for Long Haul levels.
    var steps: [LongHaulStep]? = nil
    /// The tool and goals, for Garage levels.
    var garage: GarageSpec? = nil
    /// The Finder window and steps, for Finder Translate levels (shown at `{{gui}}` in lesson.md).
    var finder: FinderScene? = nil
    var args: [String] = []
    var stdin = ""
    var portable = false
    var shellcheckAllow: [String] = []
    var usesGlovebox = false
    var dataBankFiles: [String] = []

    var lesson = ""
    var starterCode = ""
    var solutionCode = ""
    var checkCode = ""
    var setupCode: String? = nil

    /// The folder the level was loaded from (nil for levels made in code, e.g. in tests).
    var folder: URL? = nil
    /// The level's `files/` fixture folder, if it has one.
    var filesFolder: URL? = nil

    /// A job that runs `code` the way this level does: its shell, arguments, stdin, setup,
    /// fixture files and time limit, with or without its checks.
    /// For a Terminal level, `code` is the commands typed, one per line, and they also become
    /// the history `expect_history` reads.
    func job(code: String, check: Bool = true, shell: ShellKind? = nil) -> ShellJob {
        var job = ShellJob(shell: shell ?? self.shell, code: code, args: args, stdin: stdin, setup: setupCode,
                           files: filesFolder, checks: check && !checkCode.isEmpty ? checkCode : nil, timeLimit: timeLimit)
        if type == .terminal {
            job.history = code.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        return job
    }
}
