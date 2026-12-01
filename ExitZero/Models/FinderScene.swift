import Foundation

/// What a Finder Translate level shows: a Finder window and the steps someone takes in it,
/// drawn as cards (`finder` in level.json). The learner writes the commands that do the same.
///
///     "finder": {
///       "folder": "Downloads",
///       "items": ["IMG_0001.HEIC", "IMG_0002.HEIC", "notes.txt"],
///       "steps": [
///         {"action": "new_folder", "name": "Photos 2024", "caption": "File ▸ New Folder"},
///         {"action": "select", "items": ["IMG_0001.HEIC", "IMG_0002.HEIC"], "caption": "⌘-click the photos"},
///         {"action": "move", "items": ["IMG_0001.HEIC", "IMG_0002.HEIC"], "to": "Photos 2024"}
///       ]
///     }
///
/// Actions: `select`, `new_folder` (name), `move` (items, to: a folder in the window), `copy`
/// (items, to), `rename` (from, to), `trash` (items), `duplicate` (items: "name copy.ext"),
/// `open` (items). Names ending in `/` are folders.
struct FinderScene: Hashable, Sendable, Decodable {
    struct Step: Hashable, Sendable, Decodable {
        let action: String
        var items: [String]? = nil
        var name: String? = nil
        var to: String? = nil
        var from: String? = nil
        var caption: String? = nil
    }

    /// One row in the drawn window.
    struct Row: Hashable, Sendable {
        let name: String
        let isFolder: Bool
        var selected = false
        var highlight = false
        /// Things moved or copied into this folder so far.
        var contains = 0
    }

    /// The window after a step, and what the step did.
    struct Frame: Hashable, Sendable, Identifiable {
        let id: Int
        let step: Step
        let rows: [Row]
        /// A short label for the action: "File ▸ New Folder", "Drag to Photos 2024"…
        let badge: String
    }

    let folder: String
    let items: [String]
    let steps: [Step]

    static let actions: Set<String> = ["select", "new_folder", "move", "copy", "rename", "trash", "duplicate", "open"]

    /// Each step's window, in order.
    var frames: [Frame] {
        var rows = items.map { Row(name: $0.hasSuffix("/") ? String($0.dropLast()) : $0, isFolder: $0.hasSuffix("/")) }
        var frames: [Frame] = []
        func sort() { rows.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending } }
        sort()
        for (index, step) in steps.enumerated() {
            for i in rows.indices { rows[i].selected = false; rows[i].highlight = false }
            let names = Set(step.items ?? [])
            var badge = ""
            switch step.action {
            case "select":
                for i in rows.indices where names.contains(rows[i].name) { rows[i].selected = true }
                badge = "Select \(names.count) item\(names.count == 1 ? "" : "s")"
            case "new_folder":
                let name = step.name ?? "untitled folder"
                rows.append(Row(name: name, isFolder: true, highlight: true))
                sort()
                badge = "File ▸ New Folder"
            case "move", "copy":
                let target = step.to ?? ""
                if step.action == "move" { rows.removeAll { names.contains($0.name) } }
                else { for i in rows.indices where names.contains(rows[i].name) { rows[i].selected = true } }
                if let i = rows.firstIndex(where: { $0.name == target }) {
                    rows[i].contains += names.count
                    rows[i].highlight = true
                }
                badge = step.action == "move" ? "Drag to \(target)" : "⌥-drag (copy) to \(target)"
            case "rename":
                if let i = rows.firstIndex(where: { $0.name == step.from }) {
                    rows[i] = Row(name: step.to ?? rows[i].name, isFolder: rows[i].isFolder, highlight: true, contains: rows[i].contains)
                }
                sort()
                badge = "Rename"
            case "trash":
                rows.removeAll { names.contains($0.name) }
                badge = "Move to Trash (⌘⌫)"
            case "duplicate":
                for name in names {
                    let ns = name as NSString
                    let copy = ns.pathExtension.isEmpty ? "\(name) copy" : "\(ns.deletingPathExtension) copy.\(ns.pathExtension)"
                    rows.append(Row(name: copy, isFolder: false, highlight: true))
                }
                sort()
                badge = "File ▸ Duplicate"
            case "open":
                for i in rows.indices where names.contains(rows[i].name) { rows[i].selected = true }
                badge = "Double-click to open"
            default:
                badge = step.action
            }
            frames.append(Frame(id: index, step: step, rows: rows, badge: badge))
        }
        return frames
    }
}
