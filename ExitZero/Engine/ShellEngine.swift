import Foundation

/// One piece of code to run in the sandbox: the `job.json` that `Shell/runner.zsh` reads (its
/// header documents every field).
struct ShellJob: Encodable, Sendable {
    var shell: ShellKind = .bash
    /// Overrides the shell's usual path (Settings, Step 15).
    var shellPath: String? = nil
    var code: String
    var args: [String] = []
    var stdin = ""
    /// A level's setup.sh, run silently first.
    var setup: String? = nil
    /// A level's `files/` folder, copied into the work folder.
    var files: URL? = nil
    /// A level's check.zsh.
    var checks: String? = nil
    var timeLimit: Double = 10
    var trace = false
    var outputLimit = 262_144
    /// Keep the run folder (for debugging).
    var keep = false
    /// Return the text of small files in the work folder (the Files tab's viewer).
    var captureFiles = false
    /// "script" (the default) or "terminal" (a live shell; see `TerminalSession`).
    var mode = "script"
    /// Terminal levels' Check: the commands typed, for `expect_history`.
    var history: [String]? = nil

    enum CodingKeys: String, CodingKey {
        case shell, shellPath = "shell_path", code, args, stdin, setup, files, checks
        case timeLimit = "time_limit", trace, outputLimit = "output_limit", keep
        case captureFiles = "capture_files", mode, history
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(shell, forKey: .shell)
        try c.encodeIfPresent(shellPath, forKey: .shellPath)
        try c.encode(code, forKey: .code)
        try c.encode(args, forKey: .args)
        try c.encode(stdin, forKey: .stdin)
        try c.encodeIfPresent(setup, forKey: .setup)
        try c.encodeIfPresent(files?.path, forKey: .files)
        try c.encodeIfPresent(checks, forKey: .checks)
        try c.encode(timeLimit, forKey: .timeLimit)
        try c.encode(trace, forKey: .trace)
        try c.encode(outputLimit, forKey: .outputLimit)
        try c.encode(keep, forKey: .keep)
        try c.encode(captureFiles, forKey: .captureFiles)
        try c.encode(mode, forKey: .mode)
        try c.encodeIfPresent(history, forKey: .history)
    }
}

/// What a run did: the `result.json` that `Shell/runner.zsh` writes.
struct ShellRunResult: Decodable, Sendable {
    enum Status: String, Decodable, Sendable {
        /// The shell exited by itself; see `exitCode`.
        case ok
        case timeout, killed
        /// sandbox-exec is missing or didn't work, so nothing ran.
        case sandboxUnavailable = "sandbox_unavailable"
        case runnerError = "runner_error"
    }

    struct Chunk: Decodable, Hashable, Sendable {
        enum Stream: String, Decodable, Sendable { case out, err }
        let stream: Stream
        let text: String
    }

    /// The shell's state at exit, as its own `declare -p` / `typeset -p` and friends printed it.
    struct FinalState: Decodable, Sendable {
        let skipped: Bool
        let reason: String?
        let vars: String?
        let functions: String?
        let aliases: String?
        let options: String?
        let pwd: String?
    }

    struct TreeEntry: Decodable, Hashable, Sendable {
        enum Kind: String, Decodable, Sendable { case file, dir, link }
        let path: String
        let type: Kind
        let size: Int
        /// Octal permissions, e.g. "644".
        let mode: String
        let hash: String?
        let target: String?
    }

    /// One run of the learner's script that the checks did (`run_script`).
    struct Rerun: Decodable, Hashable, Sendable {
        let args: [String]
        let status: String
        let exit: Int?
    }

    struct MockCall: Decodable, Hashable, Sendable {
        let cmd: String
        let args: [String]
    }

    let status: Status
    let message: String?
    let exitCode: Int?
    let signal: Int?
    let duration: Double
    let stdout: String
    let stderr: String
    let stdoutBytes: Int
    let stderrBytes: Int
    let stdoutTruncated: Bool
    let stderrTruncated: Bool
    let interleaved: [Chunk]
    let trace: [String]
    let state: FinalState
    let treeBefore: [TreeEntry]
    let treeAfter: [TreeEntry]
    /// Text of small files after the run, by path (when the job asked for it).
    let files: [String: String]
    let mocks: [MockCall]
    let checks: [CheckResult]
    let reruns: [Rerun]
    /// Badge ids the checks asked for (`badge ID` in check.zsh), awarded if the level is cleared.
    let badges: [String]
    /// There were checks and every one passed, none of them internal.
    let passed: Bool
    let runFolder: String?

    enum CodingKeys: String, CodingKey {
        case status, message, exitCode = "exit_code", signal, duration, stdout, stderr
        case stdoutBytes = "stdout_bytes", stderrBytes = "stderr_bytes"
        case stdoutTruncated = "stdout_truncated", stderrTruncated = "stderr_truncated"
        case interleaved, trace, state, treeBefore = "tree_before", treeAfter = "tree_after", files
        case mocks, checks, reruns, badges, passed, runFolder = "run_folder"
    }

    /// The shell ran to the end and exited 0.
    var exitedZero: Bool { status == .ok && exitCode == 0 }
}

/// Runs shell code through `Shell/runner.zsh`, which puts it in a sandbox (see the runner's
/// header and PLAN.md §2). Each run is a fresh `zsh runner.zsh job.json result.json` process.
///
/// The runner enforces the code's own time limit. This actor adds a watchdog on the runner
/// itself: if the runner hasn't finished well after everything it could legitimately do, it is
/// sent SIGTERM (its trap kills the code's whole process group and deletes the run folder), and
/// SIGKILL two seconds later. Cancelling the calling task does the same.
actor ShellEngine {
    enum EngineError: LocalizedError {
        case runnerMissing(String)
        case runnerFailed(status: Int32, stderr: String)
        case unreadableResult(String)
        case watchdog(Double)

        var errorDescription: String? {
            switch self {
            case .runnerMissing(let path): "Exit Zero's shell runner is missing (\(path))."
            case .runnerFailed(let status, let stderr):
                "The shell runner failed (status \(status))\(stderr.isEmpty ? "." : ": \(stderr)")"
            case .unreadableResult(let why): "The shell runner's result couldn't be read: \(why)"
            case .watchdog(let seconds): "The shell runner didn't finish within \(Int(seconds)) seconds and was stopped."
            }
        }
    }

    nonisolated let runnerURL: URL

    init(runnerURL: URL) throws {
        guard FileManager.default.isReadableFile(atPath: runnerURL.path) else {
            throw EngineError.runnerMissing(runnerURL.path)
        }
        self.runnerURL = runnerURL
    }

    /// The runner inside the app bundle (`Contents/Resources/Shell/runner.zsh`).
    static func bundled() throws -> ShellEngine {
        guard let url = Bundle.main.url(forResource: "runner", withExtension: "zsh", subdirectory: "Shell") else {
            throw EngineError.runnerMissing("Shell/runner.zsh in the app bundle")
        }
        return try ShellEngine(runnerURL: url)
    }

    /// Seconds the runner may take for a job before the watchdog stops it: the code's limit,
    /// setup's, the checks' (three times the limit plus ten, which covers checks that run the
    /// script again), plus slack for start-up and snapshots.
    static func watchdogSeconds(for job: ShellJob) -> Double {
        job.timeLimit * 5 + 30
    }

    func run(_ job: ShellJob) async throws -> ShellRunResult {
        try await run(job, sandboxExec: nil)
    }

    /// Runs with a different sandbox-exec, so tests can prove the runner refuses to run code
    /// when the sandbox is missing or doesn't sandbox. (It can only make the runner refuse: the
    /// runner's self-test rejects anything that doesn't block a write.)
    func runForTesting(_ job: ShellJob, sandboxExec: String) async throws -> ShellRunResult {
        try await run(job, sandboxExec: sandboxExec)
    }

    private func run(_ job: ShellJob, sandboxExec: String?) async throws -> ShellRunResult {
        var job = job
        if job.shellPath == nil { job.shellPath = Preferences.customShellPath(for: job.shell) }
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appending(path: "ExitZero-jobs/\(UUID().uuidString)", directoryHint: .isDirectory)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }
        let jobURL = folder.appending(path: "job.json")
        let resultURL = folder.appending(path: "result.json")
        try JSONEncoder().encode(job).write(to: jobURL)

        let runner = RunnerProcess(runner: runnerURL, job: jobURL, result: resultURL, sandboxExec: sandboxExec)
        let limit = Self.watchdogSeconds(for: job)
        let status: Int32 = try await withTaskCancellationHandler {
            try await runner.run(watchdog: limit)
        } onCancel: {
            runner.stop()
        }
        try Task.checkCancellation()

        guard let data = try? Data(contentsOf: resultURL) else {
            if runner.watchdogFired { throw EngineError.watchdog(limit) }
            throw EngineError.runnerFailed(status: status, stderr: runner.stderrText)
        }
        do {
            return try JSONDecoder().decode(ShellRunResult.self, from: data)
        } catch {
            throw EngineError.unreadableResult(error.localizedDescription)
        }
    }
}

/// One `zsh runner.zsh` process, with its watchdog. Sendable by hand: the process is only
/// touched through the lock.
private final class RunnerProcess: @unchecked Sendable {
    private let process = Process()
    private let errPipe = Pipe()
    private let lock = NSLock()
    private var errData = Data()
    private(set) var watchdogFired = false

    init(runner: URL, job: URL, result: URL, sandboxExec: String?) {
        process.executableURL = URL(filePath: "/bin/zsh")
        process.arguments = [runner.path, job.path, result.path]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errPipe
        // The runner needs nothing from the app's environment but these.
        var env: [String: String] = [:]
        for key in ["HOME", "USER", "LOGNAME", "TMPDIR", "LANG"] {
            if let value = ProcessInfo.processInfo.environment[key] { env[key] = value }
        }
        env["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin"
        if let sandboxExec { env["EXITZERO_SANDBOX_EXEC"] = sandboxExec }
        process.environment = env
    }

    var stderrText: String {
        lock.withLock { String(decoding: errData.prefix(2000), as: UTF8.self) }
    }

    func run(watchdog seconds: Double) async throws -> Int32 {
        errPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let chunk = handle.availableData
            guard let self, !chunk.isEmpty else { return }
            self.lock.withLock { if self.errData.count < 64_000 { self.errData.append(chunk) } }
        }
        defer { errPipe.fileHandleForReading.readabilityHandler = nil }

        return try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { process in
                continuation.resume(returning: process.terminationStatus)
            }
            do {
                try lock.withLock { try process.run() }
            } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: error)
                return
            }
            let pid = process.processIdentifier
            DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [weak self] in
                guard let self else { return }
                let running = self.lock.withLock { self.process.isRunning }
                guard running else { return }
                self.lock.withLock { self.watchdogFired = true }
                self.stop(pid: pid)
            }
        }
    }

    /// SIGTERM now (the runner's trap cleans up), SIGKILL two seconds later if it's still there.
    func stop(pid: Int32? = nil) {
        let target: Int32 = pid ?? lock.withLock { process.isRunning ? process.processIdentifier : 0 }
        guard target > 0 else { return }
        kill(target, SIGTERM)
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.lock.withLock({ self.process.isRunning }) else { return }
            kill(target, SIGKILL)
        }
    }
}
