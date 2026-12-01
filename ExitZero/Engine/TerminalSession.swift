import Foundation
import Observation

/// A live, sandboxed shell for terminal levels: you type one command at a time and its output
/// appears underneath, like Terminal. Variables, the current folder and files persist from one
/// command to the next until Reset.
///
/// It runs `Shell/runner.zsh` in terminal mode (a shell reading commands from a pipe, inside the
/// usual sandbox). Each command is sent base64-encoded and `eval`ed, so quotes and half-finished
/// lines can't confuse the shell, with `</dev/null` so a command that waits for input (`cat`)
/// doesn't swallow the next one. After it, the shell prints a marker with the exit status and
/// the current folder on stdout, and a marker on stderr; the command is done when both arrive.
/// Ctrl-C (`interrupt()`) asks the runner to send SIGINT to what the shell started, not to the
/// shell itself. A command that runs longer than `commandLimit` is interrupted automatically.
@MainActor @Observable
final class TerminalSession {
    struct Entry: Identifiable, Hashable {
        enum Kind: Hashable { case command(prompt: String), output, error, note }
        let id: Int
        let kind: Kind
        var text: String
    }

    /// One typed command and how it ended.
    struct HistoryItem: Hashable, Sendable {
        let command: String
        var status: Int?
        var interrupted = false
        var done: Bool { status != nil }
    }

    enum State: Equatable { case starting, ready, running, exited, failed(String) }

    private(set) var entries: [Entry] = []
    private(set) var history: [HistoryItem] = []
    private(set) var state: State = .starting
    /// The folder the shell is in, as the prompt shows it.
    private(set) var promptFolder = "glovebox"
    /// What the prompt calls the starting folder (the drive for levels; the folder's own name
    /// at the Scratch Camp).
    var rootName = "glovebox" { didSet { if promptFolder == oldValue { promptFolder = rootName } } }
    /// The draft at the prompt, and where ↑/↓ are in the history.
    var input = ""
    private var historyCursor: Int?
    private var savedDraft = ""

    let shell: ShellKind
    let commandLimit: Double
    private let runnerURL: URL?
    private let jobBuilder: () -> ShellJob
    private var process: Process?
    private var stdinHandle: FileHandle?
    private var outBuffer = Data()
    private var errBuffer = Data()
    private var outDone = false
    private var errDone = false
    private var pendingStatus: Int?
    private var workFolder: String?
    private var nextID = 0
    private var limitTask: Task<Void, Never>?
    private var generation = 0
    /// Output kept on screen, in characters (older entries are dropped).
    static let maxTranscript = 200_000

    private static let marker: UInt8 = 0x1E

    init(shell: ShellKind, commandLimit: Double, runnerURL: URL?, job: @escaping () -> ShellJob) {
        self.shell = shell
        self.commandLimit = commandLimit
        self.runnerURL = runnerURL
        self.jobBuilder = job
    }

    var isBusy: Bool { state == .running || state == .starting }

    // MARK: Starting and stopping

    func start() {
        stop()
        generation += 1
        let thisGeneration = generation
        entries = []
        outBuffer = Data(); errBuffer = Data()
        workFolder = nil
        promptFolder = rootName
        guard let runnerURL else {
            state = .failed("Exit Zero's shell runner is missing.")
            return
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: "ExitZero-terminal/\(UUID().uuidString)")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var job = jobBuilder()
            if job.shellPath == nil { job.shellPath = Preferences.customShellPath(for: job.shell) }
            job.mode = "terminal"
            try JSONEncoder().encode(job).write(to: folder.appending(path: "job.json"))
        } catch {
            state = .failed(error.localizedDescription)
            return
        }
        let process = Process()
        process.executableURL = URL(filePath: "/bin/zsh")
        process.arguments = [runnerURL.path, folder.appending(path: "job.json").path, folder.appending(path: "result.json").path]
        var env: [String: String] = [:]
        for key in ["HOME", "USER", "LOGNAME", "TMPDIR", "LANG"] {
            if let value = ProcessInfo.processInfo.environment[key] { env[key] = value }
        }
        env["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = env
        let inPipe = Pipe(), outPipe = Pipe(), errPipe = Pipe()
        process.standardInput = inPipe
        process.standardOutput = outPipe
        process.standardError = errPipe
        outPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            Task { @MainActor in self?.received(data, isError: false, generation: thisGeneration) }
        }
        errPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            Task { @MainActor in self?.received(data, isError: true, generation: thisGeneration) }
        }
        process.terminationHandler = { [weak self] _ in
            Task { @MainActor in
                guard let self, self.generation == thisGeneration else { return }
                self.ended()
                try? FileManager.default.removeItem(at: folder)
            }
        }
        do {
            try process.run()
        } catch {
            state = .failed(error.localizedDescription)
            return
        }
        self.process = process
        stdinHandle = inPipe.fileHandleForWriting
        state = .starting
        // A first, empty command: its marker says the shell is ready and where it is.
        write(Self.wrap(""))
    }

    /// Ends the shell and everything it started (the runner's trap cleans up the sandbox).
    func stop() {
        limitTask?.cancel()
        if let process, process.isRunning {
            process.terminate()
        }
        try? stdinHandle?.close()
        stdinHandle = nil
        process = nil
    }

    /// A fresh shell in a fresh copy of the level's files, with an empty history.
    func reset() {
        history = []
        historyCursor = nil
        input = ""
        start()
    }

    // MARK: Commands

    /// Runs what's at the prompt.
    func submit() {
        let command = input
        guard state == .ready, !command.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        input = ""
        historyCursor = nil
        append(.command(prompt: prompt), command)
        history.append(HistoryItem(command: command))
        state = .running
        outDone = false; errDone = false; pendingStatus = nil
        write(Self.wrap(command))
        let generation = self.generation
        let count = history.count
        limitTask?.cancel()
        limitTask = Task { [weak self, commandLimit] in
            try? await Task.sleep(for: .seconds(commandLimit))
            guard !Task.isCancelled, let self, self.generation == generation, self.state == .running,
                  self.history.count == count else { return }
            self.append(.note, "Stopped after \(Int(commandLimit)) seconds. Commands in terminal levels should finish quickly.")
            self.interrupt()
        }
    }

    /// Ctrl-C: stops the command that's running.
    func interrupt() {
        guard state == .running, let process, process.isRunning else { return }
        if !history.isEmpty { history[history.count - 1].interrupted = true }
        kill(process.processIdentifier, SIGUSR1)
    }

    /// ↑ and ↓ at the prompt.
    func historyUp() {
        guard !history.isEmpty else { return }
        if historyCursor == nil { savedDraft = input; historyCursor = history.count }
        historyCursor = max(0, (historyCursor ?? 0) - 1)
        input = history[historyCursor!].command
    }

    func historyDown() {
        guard let cursor = historyCursor else { return }
        if cursor + 1 >= history.count {
            historyCursor = nil
            input = savedDraft
        } else {
            historyCursor = cursor + 1
            input = history[cursor + 1].command
        }
    }

    var prompt: String { "\(promptFolder) \(shell == .zsh ? "%" : "$")" }

    /// The commands that finished normally, in order: what a Check replays.
    var completedCommands: [String] { history.filter { $0.done && !$0.interrupted }.map(\.command) }

    /// A shell line that runs `command` and then prints the markers.
    static func wrap(_ command: String) -> String {
        let encoded = Data(command.utf8).base64EncodedString()
        return "__ez_c=$(printf %s '\(encoded)' | /usr/bin/base64 -D); (exit ${__ez_last:-0}); "
            + "eval \"$__ez_c\" </dev/null; __ez_last=$?; "
            + "printf '\\036EZ:%s:%s\\036' \"$__ez_last\" \"$PWD\"; printf '\\036' >&2\n"
    }

    /// The same commands as a script, for a Check: each `eval`ed the way the prompt ran it.
    static func replayScript(_ commands: [String]) -> String {
        commands.map { command in
            let encoded = Data(command.utf8).base64EncodedString()
            return "__ez_c=$(printf %s '\(encoded)' | /usr/bin/base64 -D); eval \"$__ez_c\" </dev/null"
        }.joined(separator: "\n") + "\n"
    }

    // MARK: Output

    private func write(_ text: String) {
        guard let stdinHandle else { return }
        do { try stdinHandle.write(contentsOf: Data(text.utf8)) } catch { ended() }
    }

    private func received(_ data: Data, isError: Bool, generation: Int) {
        guard generation == self.generation, !data.isEmpty else { return }
        if isError { errBuffer.append(data) } else { outBuffer.append(data) }
        drain()
    }

    /// Moves complete text out of the buffers, watching for the markers.
    private func drain() {
        // stdout: text, then \x1E EZ:status:pwd \x1E
        while true {
            guard let start = outBuffer.firstIndex(of: Self.marker) else {
                flush(&outBuffer, kind: .output, keepIncomplete: true)
                break
            }
            if start > outBuffer.startIndex {
                var before = Data(outBuffer[outBuffer.startIndex..<start])
                flush(&before, kind: .output, keepIncomplete: false)
            }
            let rest = outBuffer[(start + 1)...]
            guard let end = rest.firstIndex(of: Self.marker) else {
                outBuffer = Data(outBuffer[start...])
                break
            }
            let body = String(decoding: outBuffer[(start + 1)..<end], as: UTF8.self)
            outBuffer = Data(outBuffer[(end + 1)...])
            if body.hasPrefix("EZ:") {
                let parts = body.dropFirst(3).split(separator: ":", maxSplits: 1).map(String.init)
                pendingStatus = Int(parts.first ?? "") ?? 0
                if parts.count > 1 { updateFolder(parts[1]) }
                outDone = true
            }
        }
        // stderr: text, then \x1E
        if let mark = errBuffer.firstIndex(of: Self.marker) {
            var before = Data(errBuffer[errBuffer.startIndex..<mark])
            flush(&before, kind: .error, keepIncomplete: false)
            errBuffer = Data(errBuffer[(mark + 1)...])
            errDone = true
        } else {
            flush(&errBuffer, kind: .error, keepIncomplete: true)
        }
        if outDone, errDone { finishCommand() }
    }

    /// Appends buffered text as an entry. With `keepIncomplete`, a trailing partial UTF-8
    /// character stays in the buffer for next time.
    private func flush(_ buffer: inout Data, kind: Entry.Kind, keepIncomplete: Bool) {
        guard !buffer.isEmpty else { return }
        var cut = buffer.endIndex
        if keepIncomplete {
            // Don't split a UTF-8 character: back up over continuation bytes and a lead byte.
            var i = buffer.endIndex
            var back = 0
            while i > buffer.startIndex, back < 4 {
                i -= 1; back += 1
                let byte = buffer[i]
                if byte & 0xC0 != 0x80 {
                    let need = byte >= 0xF0 ? 4 : byte >= 0xE0 ? 3 : byte >= 0xC0 ? 2 : 1
                    if back < need { cut = i }
                    break
                }
            }
        }
        let text = String(decoding: buffer[buffer.startIndex..<cut], as: UTF8.self)
        buffer = Data(buffer[cut...])
        if !text.isEmpty { append(kind, text) }
    }

    private func finishCommand() {
        outDone = false; errDone = false
        limitTask?.cancel()
        if state == .starting {
            state = .ready
            return
        }
        if !history.isEmpty, history[history.count - 1].status == nil {
            history[history.count - 1].status = pendingStatus ?? 0
        }
        state = .ready
    }

    private func updateFolder(_ pwd: String) {
        if workFolder == nil { workFolder = pwd }
        guard let work = workFolder else { return }
        if pwd == work { promptFolder = rootName }
        else if pwd.hasPrefix(work + "/") { promptFolder = rootName + "/" + pwd.dropFirst(work.count + 1) }
        else { promptFolder = pwd }
    }

    private func append(_ kind: Entry.Kind, _ text: String) {
        // Join consecutive output of the same kind.
        if let last = entries.last, last.kind == kind, kind == .output || kind == .error {
            entries[entries.count - 1].text += text
        } else {
            entries.append(Entry(id: nextID, kind: kind, text: text))
            nextID += 1
        }
        var total = entries.reduce(0) { $0 + $1.text.count }
        while total > Self.maxTranscript, entries.count > 1 {
            total -= entries.removeFirst().text.count
        }
    }

    private func ended() {
        limitTask?.cancel()
        if !history.isEmpty, history[history.count - 1].status == nil { history[history.count - 1].interrupted = true }
        if state != .exited {
            state = .exited
            append(.note, "The shell has exited. Press Reset to start a new one.")
        }
        process = nil
        stdinHandle = nil
    }
}
