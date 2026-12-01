import Foundation

/// All legs and levels, loaded from the `Content/` folder (ported from Sample Space).
///
///     Content/
///       leg-00-the-driveway/
///         leg.json                 id, name, skills, concepts, map_position, optional,
///                                  briefing, postcard {title, place, text}
///         01-shell-and-terminal/   a level folder (see `Level`)
///         review.json              optional Campfire cards (see `ReviewCard`)
///       glovebox/                  the generated glovebox drive (scripts/make_glovebox.swift)
///       data-bank/                 real public datasets (from Step 6)
///
/// Folder names set the order; the numbers in them are only for sorting.
struct ContentLibrary: Sendable {
    var legs: [Leg]

    var levels: [Level] { legs.flatMap(\.levels) }

    func level(id: String) -> Level? { levels.first { $0.id == id } }

    /// Every Campfire card in curriculum order: for each level, its quiz questions and then the
    /// hand-written cards tied to it.
    var reviewCards: [ReviewCard] {
        legs.flatMap { leg in
            leg.levels.flatMap { level in
                ReviewCard.fromQuiz(level) + leg.reviewCards.filter { $0.levelID == level.id }
            }
        }
    }

    /// The content shipped inside the app bundle.
    static func loadBundled() throws -> ContentLibrary {
        guard let url = Bundle.main.url(forResource: "Content", withExtension: nil) else {
            throw ContentError.missingFolder("Content")
        }
        return try load(from: url)
    }

    static func load(from root: URL) throws -> ContentLibrary {
        let glovebox = root.appending(path: "glovebox", directoryHint: .isDirectory)
        var legs = try subfolders(of: root, prefix: "leg-").map { try loadLeg(at: $0, glovebox: glovebox) }
        legs.sort { $0.id < $1.id }

        var seenLegs = Set<Int>()
        for leg in legs where !seenLegs.insert(leg.id).inserted { throw ContentError.duplicateLegID(leg.id) }
        var seen = Set<String>()
        for level in legs.flatMap(\.levels) where !seen.insert(level.id).inserted {
            throw ContentError.duplicateLevelID(level.id)
        }
        let ids = seen
        for level in legs.flatMap(\.levels) {
            for target in level.unlocks ?? [] where !ids.contains(target) {
                throw ContentError.badJSON(level.id, "unlocks \"\(target)\", which isn't a level")
            }
        }
        var seenCards = Set<String>()
        for card in legs.flatMap(\.reviewCards) where !seenCards.insert(card.id).inserted {
            throw ContentError.duplicateCardID(card.id)
        }
        return ContentLibrary(legs: legs)
    }

    // MARK: - Loading

    private static func loadLeg(at folder: URL, glovebox: URL) throws -> Leg {
        let json = folder.appending(path: "leg.json")
        let file: LegFile = try decode(json)
        if let number = Int(folder.lastPathComponent.dropFirst(4).prefix(2)), number != file.id {
            throw ContentError.badJSON(json.path, "id \(file.id) doesn't match the folder number \(number)")
        }
        var leg = Leg(id: file.id, name: file.name, skills: file.skills, concepts: file.concepts,
                      mapPosition: CGPoint(x: file.mapPosition.x, y: file.mapPosition.y),
                      isOptional: file.optional ?? false, briefing: file.briefing ?? "", postcard: file.postcard)
        leg.levels = try subfolders(of: folder)
            .filter { FileManager.default.fileExists(atPath: $0.appending(path: "level.json").path) }
            .map { try loadLevel(at: $0, glovebox: glovebox) }
        if !leg.levels.isEmpty, leg.postcard == nil {
            throw ContentError.badJSON(json.path, "a leg with levels needs a \"postcard\" (see STORY.md)")
        }
        let reviewURL = folder.appending(path: "review.json")
        if FileManager.default.fileExists(atPath: reviewURL.path) {
            let review: ReviewFile = try decode(reviewURL)
            switch review.reviewCards(levelIDs: Set(leg.levels.map(\.id))) {
            case .success(let cards): leg.reviewCards = cards
            case .failure(let error): throw ContentError.badJSON(reviewURL.path, "card \(error.card): \(error.problem)")
            }
        }
        return leg
    }

    private static func loadLevel(at folder: URL, glovebox: URL) throws -> Level {
        let json = folder.appending(path: "level.json")
        let file: LevelFile = try decode(json)
        if file.type.isQuiz, (file.quiz ?? []).isEmpty {
            throw ContentError.badJSON(json.path, "a \(file.type.rawValue) level needs a \"quiz\" list")
        }
        for question in file.quiz ?? [] where !question.choices.indices.contains(question.answer) {
            throw ContentError.badJSON(json.path, "quiz answer \(question.answer) is not one of the choices")
        }
        if file.type == .predict, file.quiz?.contains(where: { $0.code == nil }) == true {
            throw ContentError.badJSON(json.path, "every Predict question needs \"code\"")
        }
        if file.type == .garage {
            guard let garage = file.garage else {
                throw ContentError.badJSON(json.path, "a garage level needs a \"garage\" object")
            }
            for goal in garage.goals {
                for condition in goal.when where garage.tool.readings[condition.reading] == nil {
                    throw ContentError.badJSON(json.path, "\(garage.tool.title) has no reading \"\(condition.reading)\"")
                }
            }
        }
        if file.type == .finderTranslate {
            guard let finder = file.finder, !finder.steps.isEmpty else {
                throw ContentError.badJSON(json.path, "a finder_translate level needs a \"finder\" object with steps")
            }
            for step in finder.steps where !FinderScene.actions.contains(step.action) {
                throw ContentError.badJSON(json.path, "unknown Finder action \"\(step.action)\"")
            }
        }
        if file.type == .longHaul, (file.steps ?? []).count < 2 {
            throw ContentError.badJSON(json.path, "a long_haul level needs a \"steps\" list with at least two steps")
        }
        let shell = file.shell ?? .bash
        let ext = shell.fileExtension
        // Quiz levels don't use the editor, so their script files are optional.
        func code(_ name: String) throws -> String {
            file.type.isQuiz ? ((try? text(folder, name)) ?? "") : try text(folder, name)
        }
        // `"files": "glovebox"` runs the level in a copy of the whole drive; otherwise its own files/.
        if let name = file.files, name != "glovebox" {
            throw ContentError.badJSON(json.path, "\"files\" can only be \"glovebox\" (or leave it out and use a files/ folder)")
        }
        let files = file.files == "glovebox" ? glovebox : folder.appending(path: "files", directoryHint: .isDirectory)
        // Quiz levels default to par = one answer per question (every one right first time).
        let par = file.par ?? (file.type.isQuiz ? file.quiz?.count ?? 2 : 2)
        return Level(
            id: file.id, title: file.title, summary: file.summary ?? "", type: file.type, shell: shell,
            miles: file.miles, par: par, hints: file.hints ?? [], unlocks: file.unlocks,
            timeLimit: file.timeLimit ?? 10, quiz: file.quiz, steps: file.steps, garage: file.garage, finder: file.finder,
            args: file.args ?? [], stdin: file.stdin ?? "", portable: file.portable ?? false,
            shellcheckAllow: file.shellcheckAllow ?? [], usesGlovebox: file.glovebox ?? false,
            dataBankFiles: file.dataBank ?? [],
            lesson: try text(folder, "lesson.md"),
            starterCode: try code("starter.\(ext)"),
            solutionCode: try code("solution.\(ext)"),
            checkCode: try code("check.zsh"),
            setupCode: try? text(folder, "setup.sh"),
            folder: folder,
            filesFolder: FileManager.default.fileExists(atPath: files.path) ? files : nil)
    }

    private static func subfolders(of folder: URL, prefix: String = "") throws -> [URL] {
        try FileManager.default
            .contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey],
                                 options: .skipsHiddenFiles)
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .filter { $0.lastPathComponent.hasPrefix(prefix) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func text(_ folder: URL, _ name: String) throws -> String {
        let url = folder.appending(path: name)
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw ContentError.missingFile(url.path)
        }
    }

    private static func decode<T: Decodable>(_ url: URL) throws -> T {
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(T.self, from: Data(contentsOf: url))
        } catch {
            throw ContentError.badJSON(url.path, String(describing: error))
        }
    }
}

enum ContentError: Error, LocalizedError, Equatable {
    case missingFolder(String)
    case missingFile(String)
    case badJSON(String, String)
    case duplicateLegID(Int)
    case duplicateLevelID(String)
    case duplicateCardID(String)

    var errorDescription: String? {
        switch self {
        case .missingFolder(let name): "The \(name) folder is missing from the app."
        case .missingFile(let path): "Missing level file: \(path)"
        case .badJSON(let path, let detail): "Couldn't read \(path): \(detail)"
        case .duplicateLegID(let id): "Two legs share the id \(id)."
        case .duplicateLevelID(let id): "Two levels share the id \"\(id)\"."
        case .duplicateCardID(let id): "Two Campfire cards share the id \"\(id)\"."
        }
    }
}

// MARK: - File formats

private struct LegFile: Decodable {
    struct Point: Decodable { let x: Double, y: Double }
    let id: Int
    let name: String
    let skills: String
    let concepts: String
    let mapPosition: Point
    let optional: Bool?
    let briefing: String?
    let postcard: Postcard?
}

private struct LevelFile: Decodable {
    let id: String
    let title: String
    let summary: String?
    let type: LevelType
    let shell: ShellKind?
    let miles: Int
    let par: Int?
    let hints: [String]?
    let unlocks: [String]?
    let timeLimit: Double?
    let quiz: [QuizQuestion]?
    let steps: [LongHaulStep]?
    let garage: GarageSpec?
    let finder: FinderScene?
    let args: [String]?
    let stdin: String?
    let portable: Bool?
    let shellcheckAllow: [String]?
    let glovebox: Bool?
    let files: String?
    let dataBank: [String]?
}
