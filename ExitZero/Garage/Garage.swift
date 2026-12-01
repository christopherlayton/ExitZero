import Foundation

/// The Garage's interactive tools. Each publishes named numeric **readings**; a Garage level's
/// goals are conditions on them (ported from Sample Space's labs). Steps 10 and 13 add the rest
/// of the tools listed in PLAN.md.
enum GarageTool: String, Sendable, Codable, CaseIterable, Identifiable {
    case expansionEngine = "expansion_engine"
    case pipelineGarage = "pipeline_garage"
    case globGarden = "glob_garden"
    case permissionsPanel = "permissions_panel"
    case redirectionPlumbing = "redirection_plumbing"
    case exitCodeJunction = "exit_code_junction"
    case regexRoadSigns = "regex_road_signs"
    case processTree = "process_tree"
    case pathFinder = "path_finder"
    case cronClock = "cron_clock"

    var id: Self { self }

    var title: String {
        switch self {
        case .expansionEngine: "Expansion Engine"
        case .pipelineGarage: "Pipeline Garage"
        case .globGarden: "Glob Garden"
        case .permissionsPanel: "Permissions Panel"
        case .redirectionPlumbing: "Redirection Plumbing"
        case .exitCodeJunction: "Exit Code Junction"
        case .regexRoadSigns: "Regex Road Signs"
        case .processTree: "Process Tree"
        case .pathFinder: "PATH Finder"
        case .cronClock: "Cron Clock"
        }
    }

    var symbol: String {
        switch self {
        case .expansionEngine: "gearshape.2"
        case .pipelineGarage: "arrow.right.arrow.left"
        case .globGarden: "leaf"
        case .permissionsPanel: "lock.shield"
        case .redirectionPlumbing: "drop"
        case .exitCodeJunction: "arrow.triangle.branch"
        case .regexRoadSigns: "textformat.abc"
        case .processTree: "point.3.connected.trianglepath.dotted"
        case .pathFinder: "signpost.right"
        case .cronClock: "clock"
        }
    }

    var blurb: String {
        switch self {
        case .expansionEngine: "Type a command line and watch Bash turn it into arguments, one expansion at a time."
        case .pipelineGarage: "Build a pipeline from commands and see the text that flows out of every stage."
        case .globGarden: "Type a glob and watch the matching files light up, in Bash or zsh."
        case .permissionsPanel: "Toggle rwx bits; octal, symbolic and ls -l update together."
        case .redirectionPlumbing: "Reroute stdout and stderr one redirection at a time, and see where each ends up."
        case .exitCodeJunction: "Drive an exit status through &&, || and ;, with or without set -e."
        case .regexRoadSigns: "Test a pattern against lines with grep, grep -E or zsh, matches highlighted."
        case .processTree: "Subshells, child shells, pipes and jobs: see which process holds which variable."
        case .pathFinder: "How a command name is found: alias, function, builtin, then $PATH in order."
        case .cronClock: "A cron line and a launchd schedule side by side, with the next ten runs."
        }
    }

    /// Every reading the tool publishes, with what it means. Goals may only use these names
    /// (a test checks the content).
    var readings: [String: String] {
        switch self {
        case .expansionEngine: [
            "args": "arguments the command receives (not counting its name)",
            "brace_words": "extra words made by brace expansion",
            "split": "1 when word splitting changed the words",
            "globbed": "1 when a wildcard matched files",
            "unmatched_glob": "1 when a wildcard matched nothing (Bash leaves it as typed)",
            "bash_agrees": "1 when real Bash, asked, gave the same arguments",
        ]
        case .pipelineGarage: [
            "stages": "commands in the pipeline",
            "lines": "lines coming out of the last stage",
            "matches_target": "1 when the last stage's output is exactly the goal's",
            "errors": "1 when a stage wrote to stderr",
        ]
        case .globGarden: [
            "matches": "files the pattern matched",
            "files": "files in the garden",
            "no_match": "1 when the pattern matched nothing",
            "zsh": "1 when the shell is zsh",
            "dotfile_matched": "1 when a hidden (dot) file matched",
            "into_folders": "1 when a match is inside a folder",
        ]
        case .permissionsPanel: [
            "octal": "the mode as an octal number, e.g. 755",
            "owner_can_run": "1 when the owner has x",
            "others_can_read": "1 when others have r",
            "others_can_write": "1 when others have w",
            "is_folder": "1 when it's a folder",
        ]
        case .redirectionPlumbing: [
            "steps": "redirections added",
            "out_in_file": "1 when stdout ends up in a file",
            "err_in_file": "1 when stderr ends up in a file",
            "out_on_screen": "1 when stdout reaches the screen",
            "err_on_screen": "1 when stderr reaches the screen",
            "same_file": "1 when both end up in the same file",
            "err_in_pipe": "1 when stderr goes down the pipe",
            "err_thrown_away": "1 when stderr goes to /dev/null",
        ]
        case .exitCodeJunction: [
            "commands": "commands in the chain",
            "ran": "commands that ran",
            "skipped": "commands that were skipped",
            "status": "the final exit status, $?",
            "set_e_stopped": "1 when set -e ended the script",
            "set_e": "1 when set -e is on",
        ]
        case .regexRoadSigns: [
            "matched": "lines that matched",
            "lines": "lines tested",
            "ere": "1 in grep -E mode",
            "bre": "1 in grep (basic) mode",
            "zsh": "1 in zsh pattern mode",
            "error": "1 when the tool reported an error",
        ]
        case .processTree: [
            "processes": "processes started besides the main shell",
            "subshells": "subshells started (( ), Bash pipes, & jobs)",
            "children": "child shells started (a new bash or zsh)",
            "exported": "variables the main shell exports",
            "shows": "echo lines",
            "change_lost": "1 when an echo shows that a change made in a subshell or child didn't come back",
            "change_kept": "1 when a change made inside a zsh pipe's last part was still there afterwards",
            "child_saw_export": "1 when a child shell printed a variable its parent exported",
            "child_missed_var": "1 when a child shell didn't see a variable its parent set but didn't export",
            "zsh": "1 when the shell is zsh",
            "shell_agrees": "1 when the real shell, asked, printed the same lines",
        ]
        case .pathFinder: [
            "found": "1 when the name means something",
            "kind": "what runs: 1 alias, 2 keyword, 3 function, 4 builtin, 5 a file in $PATH, 0 not found",
            "candidates": "things the name could mean (type -a)",
            "shadowed": "1 when more than one thing has the name",
            "first_folder": "which $PATH folder the file that runs is in (1 = first), 0 if not a file",
            "runs_from_system": "1 when the file that runs is one of macOS's own (/usr/bin, /bin, /usr/sbin, /sbin)",
            "path_folders": "folders in $PATH",
            "bash_agrees": "1 when real Bash's type -a, asked, agreed",
        ]
        case .cronClock: [
            "valid": "1 when the line is a valid schedule",
            "runs_per_week": "runs in the next seven days",
            "weekdays": "different weekdays it runs on in the next seven days",
            "hour": "the hour, when there's exactly one (else -1)",
            "minute": "the minute, when there's exactly one (else -1)",
            "launchd_entries": "dictionaries launchd's StartCalendarInterval needs",
            "uses_step": "1 when the line uses a /step",
        ]
        }
    }
}

/// A Garage level's tool, its starting settings and its goals (`garage` in level.json).
struct GarageSpec: Hashable, Sendable, Decodable {
    let tool: GarageTool
    var settings = GarageSettings()
    var goals: [GarageGoal] = []

    enum CodingKeys: String, CodingKey { case tool, settings, goals }

    init(tool: GarageTool, settings: GarageSettings = GarageSettings(), goals: [GarageGoal] = []) {
        self.tool = tool
        self.settings = settings
        self.goals = goals
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tool = try c.decode(GarageTool.self, forKey: .tool)
        settings = try c.decodeIfPresent(GarageSettings.self, forKey: .settings) ?? GarageSettings()
        goals = try c.decodeIfPresent([GarageGoal].self, forKey: .goals) ?? []
    }
}

/// Starting values for a tool. Keys in level.json are snake_case.
struct GarageSettings: Hashable, Sendable, Decodable {
    // Expansion Engine
    var line: String?
    var variables: [String: String]?
    /// Files in the pretend folder, relative paths; folders end in `/`.
    var files: [String]?

    // Pipeline Garage (runs in a copy of the glovebox drive)
    /// The commands the pipeline starts with, one per stage.
    var stages: [String]?
    /// A pipeline whose output is the goal (`matches_target`).
    var target: String?

    // Glob Garden (also uses `line` as the pattern and `files`), Regex Road Signs (`line` is the
    // pattern, `files` the lines to test)
    var shell: ShellKind?
    /// "bre", "ere" or "zsh".
    var regexMode: String?

    // Permissions Panel: the starting mode, e.g. "644"
    var mode: String?

    // Redirection Plumbing: start with the command piped into `cat -n`
    var piped: Bool?
}

/// One goal: met when every condition holds at the same moment. Once met it stays met.
struct GarageGoal: Hashable, Sendable, Decodable {
    let text: String
    var detail: String?
    let when: [GarageCondition]

    func isMet(by readings: [String: Double]) -> Bool {
        !when.isEmpty && when.allSatisfy { $0.holds(in: readings) }
    }
}

/// A condition on one reading: `equals` (± `tolerance`), and/or `min`/`max`.
struct GarageCondition: Hashable, Sendable, Decodable {
    let reading: String
    var equals: Double?
    var tolerance: Double?
    var min: Double?
    var max: Double?

    func holds(in readings: [String: Double]) -> Bool {
        guard let value = readings[reading], value.isFinite else { return false }
        if let equals, abs(value - equals) > (tolerance ?? 1e-9) { return false }
        if let min, value < min { return false }
        if let max, value > max { return false }
        return true
    }
}

/// Which goals have been reached. Goals latch: changing things afterwards doesn't un-meet them.
struct GarageGoalTracker: Equatable, Sendable {
    let goals: [GarageGoal]
    private(set) var reached: Set<Int> = []

    init(goals: [GarageGoal]) { self.goals = goals }

    var allReached: Bool { reached.count == goals.count }
    /// The first goal not reached yet.
    var current: Int? { goals.indices.first { !reached.contains($0) } }

    /// Marks goals met by these readings. Returns the ones reached just now.
    mutating func update(_ readings: [String: Double]) -> [Int] {
        var newly: [Int] = []
        for (index, goal) in goals.enumerated() where !reached.contains(index) && goal.isMet(by: readings) {
            reached.insert(index)
            newly.append(index)
        }
        return newly
    }
}
