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

    /// Where this Mac keeps the shell (checked 2026-11-30, PLAN.md §5). Settings will be able to
    /// override these in Step 15.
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

/// One level. Step 3 loads these from folders under each leg:
///
///     level.json     id, title, summary, type, shell, miles, par, hints, unlocks, time_limit
///     lesson.md      briefing text (Markdown)
///     starter.sh     what the editor starts with (.zsh for zsh levels)
///     solution.sh    reference answer
///     check.zsh      checks, using the helpers in Shell/checks.zsh
///     setup.sh       optional: runs silently in the sandbox first
///     files/         optional fixture tree copied into the sandbox
///
/// Until then there are no levels: the Road Atlas shows the legs with no stops in them.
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

    var lesson = ""
    var starterCode = ""
    var solutionCode = ""
    var checkCode = ""
    var setupCode: String? = nil

    /// The folder the level was loaded from (nil for levels made in code, e.g. in tests).
    var folder: URL? = nil
}
