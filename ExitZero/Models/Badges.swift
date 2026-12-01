import Foundation

/// Badges: one-off achievements shown in the Logbook. (Ported from Sample Space; the list is
/// the one in PLAN.md §1.)
///
/// Some are worked out from saved progress after each clear (`earned(by:…)`). The rest depend
/// on what a run did (its code, its hidden tests, its ShellCheck report), so the game awards
/// them from run results once the shell engine and level screen exist (Steps 2, 4 and 5); those
/// are marked `fromRuns`.
struct Badge: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    /// Awarded from a run's results rather than from saved progress.
    var fromRuns = false

    static let all: [Badge] = [
        Badge(id: "first-pipe", title: "First Pipe", detail: "Clear a level with a pipeline of your own.",
              symbol: "arrow.right.arrow.left", fromRuns: true),
        Badge(id: "quote-whisperer", title: "Quote Whisperer", detail: "Complete every level in Quote Canyon.",
              symbol: "quote.opening"),
        Badge(id: "exit-zero", title: "Exit Zero",
              detail: "Write a script that exits 0 on every hidden test.", symbol: "0.circle.fill", fromRuns: true),
        Badge(id: "spaces-survivor", title: "Spaces in Filenames Survivor",
              detail: "Pass a hidden test with spaces in a filename.", symbol: "doc.text.magnifyingglass",
              fromRuns: true),
        Badge(id: "clean-inspection", title: "Clean Inspection",
              detail: "Clear a Long Haul with no ShellCheck findings.", symbol: "checkmark.seal.fill", fromRuns: true),
        Badge(id: "dotfile-decorator", title: "Dotfile Decorator", detail: "Clear a level in Dotfile Harbor.",
              symbol: "paintbrush.fill"),
        Badge(id: "bash-archaeologist", title: "Bash 3.2 Archaeologist",
              detail: "Clear a level that runs in macOS's own Bash 3.2.", symbol: "fossil.shell.fill"),
        Badge(id: "safe-hands", title: "Safe Hands",
              detail: "Use a dry run before a destructive step.", symbol: "hand.raised.fill", fromRuns: true),
        Badge(id: "night-driver", title: "Night Driver",
              detail: "Clear a level between 10 pm and 5 am.", symbol: "moon.stars.fill"),
        Badge(id: "campfire-regular", title: "Campfire Regular",
              detail: "Meet the Campfire's daily goal on 5 days.", symbol: "flame.fill"),
        Badge(id: "leg-complete", title: "Leg Complete", detail: "Clear every level in a leg.",
              symbol: "flag.fill"),
        Badge(id: "full-tank", title: "Full Tank", detail: "Earn three stars on every level in a leg.",
              symbol: "fuelpump.fill"),
    ]

    static func named(_ id: String) -> Badge? { all.first { $0.id == id } }

    /// Leg ids the leg-based badges refer to (PLAN.md §1 curriculum).
    static let quoteCanyonLegID = 3
    static let dotfileHarborLegID = 10

    /// The run-based badges a clearing Check earned, from the code and what its run did.
    ///
    /// - First Pipe: the code joins commands with `|` (a real pipe, not `||`, not in a string or
    ///   comment).
    /// - Exit Zero: the script exited 0, and so did every run the checks did with other
    ///   arguments (there must be at least one).
    /// - Spaces in Filenames Survivor: one of those runs had an argument with a space in it, and
    ///   all of them passed.
    /// - Clean Inspection: a Long Haul cleared with a passing ShellCheck check.
    /// - Any badge the level's checks asked for with `badge ID` (e.g. Safe Hands).
    static func earnedFromRun(level: Level, code: String, result: ShellRunResult?) -> Set<String> {
        var ids = Set<String>()
        let ns = code as NSString
        if ShellSyntax.tokens(in: code).contains(where: { $0.kind == .operator && ns.substring(with: $0.range) == "|" }) {
            ids.insert("first-pipe")
        }
        guard let result else { return ids }
        let rerunsOK = !result.reruns.isEmpty && result.reruns.allSatisfy { $0.status == "ok" && $0.exit == 0 }
        if result.exitCode == 0, result.status == .ok, rerunsOK { ids.insert("exit-zero") }
        if rerunsOK, result.reruns.contains(where: { $0.args.contains { $0.contains(" ") } }) {
            ids.insert("spaces-survivor")
        }
        if level.type == .longHaul, result.checks.contains(where: { $0.passed && $0.label.hasPrefix("ShellCheck") }) {
            ids.insert("clean-inspection")
        }
        for id in result.badges where Badge.named(id)?.fromRuns == true { ids.insert(id) }
        return ids
    }

    /// Night Driver's hours: from 22:00 up to (not including) 05:00, local time.
    static func isNight(_ date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 22 || hour < 5
    }

    /// The progress-based badges that saved progress has earned (whether or not they were
    /// already recorded). `clearedAt` is when the level that just passed was cleared, if any.
    static func earned(by progress: DriverProgress, legs: [Leg], clearedAt: Date?,
                       calendar: Calendar = .current) -> Set<String> {
        var ids = Set<String>()
        let cleared = progress.levels

        let complete = legs.filter { !$0.levels.isEmpty && $0.levels.allSatisfy { cleared[$0.id] != nil } }
        if !complete.isEmpty { ids.insert("leg-complete") }
        if complete.contains(where: { $0.levels.allSatisfy { cleared[$0.id]?.bestStars == 3 } }) {
            ids.insert("full-tank")
        }
        if complete.contains(where: { $0.id == quoteCanyonLegID }) { ids.insert("quote-whisperer") }
        if legs.first(where: { $0.id == dotfileHarborLegID })?.levels.contains(where: { cleared[$0.id] != nil }) == true {
            ids.insert("dotfile-decorator")
        }
        let levels = legs.flatMap(\.levels)
        if levels.contains(where: { $0.shell == .bash3 && cleared[$0.id] != nil }) {
            ids.insert("bash-archaeologist")
        }
        if progress.review.goalDays >= 5 { ids.insert("campfire-regular") }
        if let clearedAt, isNight(clearedAt, calendar: calendar) { ids.insert("night-driver") }
        return ids
    }
}
