import Foundation

/// The work folder before and after a run, merged into one list for the Files tab: every path
/// from either snapshot, marked new, changed, deleted or unchanged. Pure, so it can be tested.
struct FileChange: Identifiable, Hashable, Sendable {
    enum Status: String, Sendable { case new, changed, deleted, unchanged }

    let path: String
    let type: ShellRunResult.TreeEntry.Kind
    let status: Status
    let size: Int
    let mode: String

    var id: String { path }
    var name: String { path.split(separator: "/").last.map(String.init) ?? path }
    var depth: Int { path.split(separator: "/").count - 1 }

    /// Sorted like a file browser: by path, so a folder comes right before what's in it.
    static func compare(before: [ShellRunResult.TreeEntry], after: [ShellRunResult.TreeEntry]) -> [FileChange] {
        let old = Dictionary(before.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
        let new = Dictionary(after.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
        var changes: [FileChange] = []
        for entry in after {
            let status: Status
            if let was = old[entry.path] {
                status = was.type != entry.type || was.hash != entry.hash || was.mode != entry.mode
                    || was.target != entry.target || (entry.type == .file && entry.hash == nil && was.size != entry.size)
                    ? .changed : .unchanged
            } else {
                status = .new
            }
            changes.append(FileChange(path: entry.path, type: entry.type, status: status, size: entry.size, mode: entry.mode))
        }
        for entry in before where new[entry.path] == nil {
            changes.append(FileChange(path: entry.path, type: entry.type, status: .deleted, size: entry.size, mode: entry.mode))
        }
        // Compare path components, so "a/b" sorts right after "a" and before "a b".
        return changes.sorted { $0.path.split(separator: "/").lexicographicallyPrecedes($1.path.split(separator: "/")) }
    }

    /// Just the changes, plus the folders they're in (so a change deep down still shows where
    /// it is), in the same order.
    static func changesWithFolders(_ all: [FileChange]) -> [FileChange] {
        var keep = Set<String>()
        for change in all where change.status != .unchanged {
            keep.insert(change.path)
            var parts = change.path.split(separator: "/").dropLast()
            while !parts.isEmpty {
                keep.insert(parts.joined(separator: "/"))
                parts = parts.dropLast()
            }
        }
        return all.filter { keep.contains($0.path) }
    }
}
