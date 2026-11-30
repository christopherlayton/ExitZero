import SwiftUI

enum LegStatus: Sendable {
    case locked, current, completed
}

/// One leg of the road trip: a stop on the Road Atlas holding a run of levels.
///
/// Placeholder data for now (`Leg.placeholderAtlas`): names, skills and arrival hooks from
/// PLAN.md and STORY.md, with no levels. Step 3 replaces it with legs loaded from
/// `Content/leg-NN-slug/leg.json`.
struct Leg: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let skills: String
    let concepts: String
    /// Position on the atlas, in 0–1 coordinates.
    let mapPosition: CGPoint
    var isOptional = false
    /// Story: shown on arrival (leg panel), from `briefing` in leg.json.
    var briefing = ""
    /// Story: the Postcard recovered when every level in the leg is cleared.
    var postcard: Postcard?
    /// Levels in play order.
    var levels: [Level] = []
    /// Hand-written Campfire cards from review.json (quiz questions are added by the loader).
    var reviewCards: [ReviewCard] = []
    /// Set from saved progress by `GameModel` (see `UnlockState`).
    var status: LegStatus = .locked

    var totalMiles: Int { levels.reduce(0) { $0 + $1.miles } }
    var label: String { isOptional ? "Optional leg" : "Leg \(id)" }
}

/// One of Mags's Postcards, recovered by completing a leg. See STORY.md.
struct Postcard: Hashable, Sendable, Decodable {
    let title: String
    let place: String
    let text: String
}

/// Player stats shown in the HUD, worked out from saved progress by `GameModel`.
struct PlayerSnapshot: Sendable {
    var rank = Rank.passenger
    var miles = 0
    var stars = 0
    /// House battery, 0–1.
    var charge = 1.0
    var streak = 0
}

extension Leg {
    /// The curriculum from PLAN.md §1, laid out as a winding road from left to right, with the
    /// optional Research Rig on a spur off The Coast.
    static let placeholderAtlas: [Leg] = [
        Leg(id: 0, name: "The Driveway",
            skills: "prompt, commands, arguments, options, echo, pwd, ls, cd, man, --help, history, tab completion",
            concepts: "What a shell and a terminal are; Bash vs zsh on macOS",
            mapPosition: CGPoint(x: 0.05, y: 0.52),
            briefing: "The laptop boots to a blinking prompt. Learn to ask it where you are and what's here."),
        Leg(id: 1, name: "Cubby Hollow",
            skills: "paths, ~ . .., ls -la, mkdir -p, touch, cp, mv, rm (safely), hidden files, find, du, file",
            concepts: "The filesystem as a tree; nothing goes to the Trash",
            mapPosition: CGPoint(x: 0.119, y: 0.731),
            briefing: "The drive is a jumble. Make a home for things."),
        Leg(id: 2, name: "Pipeline Pass",
            skills: "stdin/stdout/stderr, |, >, >>, <, 2>, 2>&1, tee, /dev/null, cat head tail wc sort uniq cut tr",
            concepts: "Small tools joined by pipes; file descriptors",
            mapPosition: CGPoint(x: 0.188, y: 0.783),
            briefing: "The fuel receipts hold the route, if you can sift them."),
        Leg(id: 3, name: "Quote Canyon",
            skills: "variables, quotes, $(...), $((...)), brace expansion, globbing, printf vs echo",
            concepts: "The order of expansions; word splitting; why to quote",
            mapPosition: CGPoint(x: 0.258, y: 0.635),
            briefing: "Half the filenames have spaces and some have $ in them."),
        Leg(id: 4, name: "Shebang Springs",
            skills: "shebang, chmod +x, ./script, $PATH, $1 $# \"$@\", shift, exit, $?, read -r, set -euo pipefail",
            concepts: "Exit status as the language of success",
            mapPosition: CGPoint(x: 0.327, y: 0.401),
            briefing: "Mags's first script, where.sh, won't run."),
        Leg(id: 5, name: "Fork Junction",
            skills: "if, test / [ ] / [[ ]], string, number and file tests, && / ||, case, (( ))",
            concepts: "Conditions are commands",
            mapPosition: CGPoint(x: 0.396, y: 0.256),
            briefing: "Her notes rate campsites in three different ways."),
        Leg(id: 6, name: "Switchback Ridge",
            skills: "for, while IFS= read -r, until, break / continue, find -print0 | xargs -0, {1..10} vs seq",
            concepts: "Spaces and newlines in filenames",
            mapPosition: CGPoint(x: 0.465, y: 0.311),
            briefing: "Four hundred photos, one at a time."),
        Leg(id: 7, name: "Function Falls",
            skills: "functions, local, return vs output, arguments, source, mktemp, trap ... EXIT",
            concepts: "Scope; cleaning up after yourself",
            mapPosition: CGPoint(x: 0.535, y: 0.525),
            briefing: "Her scripts repeat themselves; give them a toolbox."),
        Leg(id: 8, name: "Sed & Awk Badlands",
            skills: "grep -E, regular expressions, sed (BSD -i ''), awk fields and sums, sort -k -t, join, paste, column",
            concepts: "Text as data; CSV pitfalls",
            mapPosition: CGPoint(x: 0.604, y: 0.734),
            briefing: "Three date formats and Windows line endings in one file."),
        Leg(id: 9, name: "Parameter Plains",
            skills: "indexed and associative arrays, ${var:-default}, ${var#} ${var%}, ${var//a/b}, ${#var}, case changes",
            concepts: "Bash vs zsh arrays (zsh counts from 1); Bash 3.2 limits",
            mapPosition: CGPoint(x: 0.673, y: 0.782),
            briefing: "Names like 2019 - Utah (final) FINAL.txt."),
        Leg(id: 10, name: "Dotfile Harbor",
            skills: ".zshrc / .zprofile / .zshenv, PROMPT, aliases, setopt, autoload, glob qualifiers, zmv",
            concepts: "Login vs interactive shells; making your own shell yours",
            mapPosition: CGPoint(x: 0.742, y: 0.631),
            briefing: "The laptop's shell still has Mags's prompt and aliases."),
        Leg(id: 11, name: "Process Pines",
            skills: "ps, &, jobs, wait, kill, signals, subshells, export, pipeline exit status, xargs -P",
            concepts: "Why cd in a subshell or | while read loses changes",
            mapPosition: CGPoint(x: 0.812, y: 0.396),
            briefing: "Her photo script takes an hour; run things side by side."),
        Leg(id: 12, name: "Mac Mesa",
            skills: "open, pbcopy/pbpaste, mdfind, plutil, defaults read, sips, osascript, say, launchd vs cron",
            concepts: "macOS-only tools; scheduling",
            mapPosition: CGPoint(x: 0.881, y: 0.255),
            briefing: "The laptop is a Mac; use what's built in."),
        Leg(id: 13, name: "The Coast",
            skills: "getopts, usage messages, logging, dry-run flags, error handling, ShellCheck, a tiny test harness",
            concepts: "Robust, readable, tested scripts",
            mapPosition: CGPoint(x: 0.95, y: 0.314),
            briefing: "Put it all together."),
        Leg(id: 14, name: "Research Rig",
            skills: "Rscript in scripts, quarto render, batch-processing data files, make basics",
            concepts: "A reproducible analysis pipeline",
            mapPosition: CGPoint(x: 0.93, y: 0.62), isOptional: true,
            briefing: "Back from the road, with data of your own."),
    ]
}
