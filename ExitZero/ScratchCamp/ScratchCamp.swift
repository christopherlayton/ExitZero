import Foundation

/// The Scratch Camp: a free shell and script editor, unscored, in the same sandbox as the levels,
/// working on a **copy** of a folder you choose (or an empty folder). The runner copies the folder
/// into a fresh throwaway work folder each time the shell starts or a script runs, so nothing done
/// here can change the original. Folders over `maxFiles` files or `maxBytes` are refused.
@MainActor @Observable
final class ScratchCamp {
    nonisolated static let maxFiles = 5_000
    nonisolated static let maxBytes: Int64 = 200 * 1_024 * 1_024

    var shell: ShellKind = .bash { didSet { if shell != oldValue { restartTerminal() } } }
    private(set) var folder: URL?
    private(set) var folderSummary: String?
    private(set) var folderError: String?
    var code = "#!/usr/bin/env bash\n# Anything goes here. It runs in the sandbox on a copy of your folder.\nls\n"
    private(set) var result: ShellRunResult?
    private(set) var runError: String?
    private(set) var running = false
    private(set) var terminal: TerminalSession

    private let engine: ShellEngine?
    private var task: Task<Void, Never>?

    init(engine: ShellEngine?) {
        self.engine = engine
        terminal = TerminalSession(shell: .bash, commandLimit: 60, runnerURL: engine?.runnerURL) { ShellJob(code: "") }
        rebuildTerminal()
    }

    var rootName: String { folder?.lastPathComponent ?? "scratch" }

    /// Uses a copy of this folder from now on, if it's small enough.
    func choose(_ url: URL?) {
        folderError = nil
        guard let url else {
            folder = nil
            folderSummary = nil
            restartTerminal()
            return
        }
        switch Self.measure(url) {
        case .success(let (files, bytes)):
            folder = url
            folderSummary = "\(files) file\(files == 1 ? "" : "s"), \(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))"
            restartTerminal()
        case .failure(let error):
            folderError = error.message
        }
    }

    struct TooBig: Error { let message: String }

    /// Counts files and bytes without following links, stopping as soon as a limit is passed.
    nonisolated static func measure(_ url: URL) -> Result<(Int, Int64), TooBig> {
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .isSymbolicLinkKey]
        guard let walker = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys, options: []) else {
            return .failure(TooBig(message: "Exit Zero couldn't read that folder."))
        }
        var files = 0
        var bytes: Int64 = 0
        for case let item as URL in walker {
            guard let values = try? item.resourceValues(forKeys: Set(keys)) else { continue }
            if values.isSymbolicLink == true { walker.skipDescendants(); continue }
            guard values.isRegularFile == true else { continue }
            files += 1
            bytes += Int64(values.fileSize ?? 0)
            if files > maxFiles {
                return .failure(TooBig(message: "That folder has more than \(maxFiles) files. Choose a smaller one (a copy is made every time the shell starts)."))
            }
            if bytes > maxBytes {
                return .failure(TooBig(message: "That folder holds more than \(ByteCountFormatter.string(fromByteCount: maxBytes, countStyle: .file)). Choose a smaller one."))
            }
        }
        return .success((files, bytes))
    }

    private func job(code: String) -> ShellJob {
        var job = ShellJob(shell: shell, code: code)
        job.files = folder
        job.timeLimit = 30
        return job
    }

    private func rebuildTerminal() {
        let shell = self.shell
        let folder = self.folder
        terminal.stop()
        terminal = TerminalSession(shell: shell, commandLimit: 60, runnerURL: engine?.runnerURL) {
            var job = ShellJob(shell: shell, code: "")
            job.files = folder
            return job
        }
        terminal.rootName = rootName
    }

    /// A fresh shell on a fresh copy.
    func restartTerminal() {
        rebuildTerminal()
        terminal.start()
    }

    func run() {
        guard let engine, !running else { return }
        running = true
        runError = nil
        let job = job(code: code)
        task = Task {
            defer { running = false }
            do {
                result = try await engine.run(job)
            } catch {
                runError = error.localizedDescription
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        running = false
    }

    func waitForRun() async { await task?.value }
}
