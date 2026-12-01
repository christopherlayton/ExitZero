import Foundation

/// The Garage's interactive tools. Each publishes named numeric **readings**; a Garage level's
/// goals are conditions on them (ported from Sample Space's labs). Steps 10 and 13 add the rest
/// of the tools listed in PLAN.md.
enum GarageTool: String, Sendable, Codable, CaseIterable, Identifiable {
    case expansionEngine = "expansion_engine"
    case pipelineGarage = "pipeline_garage"

    var id: Self { self }

    var title: String {
        switch self {
        case .expansionEngine: "Expansion Engine"
        case .pipelineGarage: "Pipeline Garage"
        }
    }

    var symbol: String {
        switch self {
        case .expansionEngine: "gearshape.2"
        case .pipelineGarage: "arrow.right.arrow.left"
        }
    }

    var blurb: String {
        switch self {
        case .expansionEngine: "Type a command line and watch Bash turn it into arguments, one expansion at a time."
        case .pipelineGarage: "Build a pipeline from commands and see the text that flows out of every stage."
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
