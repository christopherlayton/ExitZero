import Foundation
import Observation

/// One check's result, as `Shell/checks.zsh` reports it: a label, pass or fail, an optional
/// message, the Long Haul step, and whether the check itself broke (a broken level rather than
/// a learner mistake).
struct CheckResult: Hashable, Sendable, Decodable {
    var label: String
    var passed: Bool
    var message: String? = nil
    var step: Int? = nil
    var `internal`: Bool? = nil
}

/// The working state of one level: the learner's code, the last run and its output, and the
/// attempt counters that decide the stars. For quiz levels (Briefing, Predict) it holds the
/// answers so far and what the shell really printed; for Long Haul levels, the steps passed.
/// (Ported from Sample Space; the R engine became `ShellEngine`.)
@MainActor @Observable
final class LevelSession {
    enum OutputTab: String, CaseIterable, Identifiable {
        case terminal, files, trace, inspection, checks
        var id: Self { self }
    }

    enum Activity: Equatable { case idle, running, checking }

    /// What the completion card shows.
    struct Completion: Equatable {
        var score: StarScore
        var outcome: GameModel.ClearOutcome
    }

    let level: Level
    var code: String {
        didSet { if code != oldValue { model?.draftChanged(level: level, code: code) } }
    }
    /// Receives practice, clears and drafts. Set by `GameModel.session(for:)`.
    @ObservationIgnored weak var model: GameModel?

    // Last run
    private(set) var result: ShellRunResult?
    /// Why the last run couldn't happen at all (no engine, the runner failed).
    private(set) var runError: String?
    private(set) var lastRunWasCheck = false
    private(set) var checks: [CheckResult] = []
    /// Bumped each time a Check's results arrive (for sounds and VoiceOver announcements).
    private(set) var checkResultsVersion = 0
    private(set) var activity: Activity = .idle
    var outputTab: OutputTab = .terminal
    /// Record an xtrace on Run (shown in the Trace tab).
    var traceOn = false
    /// The file open in the Files tab's viewer.
    var selectedFile: String?
    /// ShellCheck's (or `zsh -n`'s) view of the code at the last Run or Check.
    private(set) var inspection: Inspection?
    private(set) var inspecting = false
    private var inspectTask: Task<Void, Never>?

    // Attempt
    private(set) var hintsShown = 0
    private(set) var solutionShown = false
    private(set) var checkAttempts = 0
    /// Run is free: counted only for interest, never for stars.
    private(set) var runCount = 0
    /// The code failed (non-zero exit or a shell error) at some point in this attempt.
    private(set) var hadErrorThisAttempt = false
    var completion: Completion?

    // Long Haul
    /// Steps passed in the last Check, counting from step 1 and stopping at the first that
    /// doesn't pass. The next step is the one in play; later steps stay locked.
    private(set) var stepsPassed = 0
    /// The step cleared by the last Check, for the "Step cleared" banner.
    var stepJustCleared: Int?

    // Quiz
    private(set) var quiz: QuizProgress
    /// What the shell printed for each Predict question, once its answer was locked in.
    private(set) var quizOutputs: [Int: ShellRunResult] = [:]
    private(set) var quizErrors: [Int: String] = [:]
    /// The Predict question whose code is running now.
    private(set) var quizRunning: Int?
    private var quizTask: Task<Void, Never>?

    /// The live shell, for Terminal levels.
    let terminal: TerminalSession?

    // Garage
    enum GarageStage: Hashable { case tool, shell }
    /// Which stage of a Garage level is showing: the tool, or "now do it in the shell".
    var garageStage: GarageStage = .tool
    private(set) var garageGoals: GarageGoalTracker
    @ObservationIgnored private(set) lazy var expansionEngine: ExpansionEngineModel? =
        level.garage?.tool == .expansionEngine ? ExpansionEngineModel(settings: level.garage!.settings, engine: engine) : nil
    @ObservationIgnored private(set) lazy var globGarden: GlobGardenModel? =
        level.garage?.tool == .globGarden ? GlobGardenModel(settings: level.garage!.settings, engine: engine) : nil
    @ObservationIgnored private(set) lazy var permissionsPanel: PermissionsPanelModel? =
        level.garage?.tool == .permissionsPanel ? PermissionsPanelModel(settings: level.garage!.settings) : nil
    @ObservationIgnored private(set) lazy var redirectionPlumbing: RedirectionPlumbingModel? =
        level.garage?.tool == .redirectionPlumbing ? RedirectionPlumbingModel(settings: level.garage!.settings) : nil
    @ObservationIgnored private(set) lazy var exitCodeJunction: ExitCodeJunctionModel? =
        level.garage?.tool == .exitCodeJunction ? ExitCodeJunctionModel(settings: level.garage!.settings) : nil
    @ObservationIgnored private(set) lazy var regexRoadSigns: RegexRoadSignsModel? =
        level.garage?.tool == .regexRoadSigns ? RegexRoadSignsModel(settings: level.garage!.settings, engine: engine) : nil
    @ObservationIgnored private(set) lazy var processTree: ProcessTreeModel? =
        level.garage?.tool == .processTree ? ProcessTreeModel(settings: level.garage!.settings, engine: engine) : nil
    @ObservationIgnored private(set) lazy var pathFinder: PathFinderModel? =
        level.garage?.tool == .pathFinder ? PathFinderModel(settings: level.garage!.settings, engine: engine) : nil
    @ObservationIgnored private(set) lazy var cronClock: CronClockModel? =
        level.garage?.tool == .cronClock ? CronClockModel(settings: level.garage!.settings) : nil
    @ObservationIgnored private(set) lazy var pipelineGarage: PipelineGarageModel? =
        level.garage?.tool == .pipelineGarage
            ? PipelineGarageModel(settings: level.garage!.settings, engine: engine, files: level.filesFolder) : nil

    private let engine: ShellEngine?
    let engineError: String?
    private var task: Task<Void, Never>?
    /// Bumped for every run, so a cancelled run that finishes late can't overwrite a newer one.
    private var generation = 0

    init(level: Level, engine: ShellEngine? = nil, engineError: String? = nil, draft: String? = nil) {
        self.level = level
        self.code = draft ?? level.starterCode
        self.engine = engine
        self.engineError = engineError
        quiz = QuizProgress(questions: level.quiz ?? [])
        garageGoals = GarageGoalTracker(goals: level.garage?.goals ?? [])
        if level.type == .terminal {
            terminal = TerminalSession(shell: level.shell, commandLimit: max(level.timeLimit, 10) * 3,
                                       runnerURL: engine?.runnerURL) {
                var job = level.job(code: "", check: false)
                job.args = []
                return job
            }
        } else {
            terminal = nil
        }
    }

    var isTerminal: Bool { terminal != nil }
    var isGarage: Bool { level.garage != nil }

    /// The shell stage (and Check) is open: always for other levels; for Garage levels once
    /// every goal is reached, or the level was cleared before.
    var garageReady: Bool {
        !isGarage || garageGoals.allReached || model?.bestStars(level.id) != nil
    }

    /// Feeds fresh tool readings to the goals. Returns the goals reached just now.
    @discardableResult
    func updateGarage(readings: [String: Double]) -> [Int] {
        guard isGarage else { return [] }
        var goals = garageGoals
        let newly = goals.update(readings)
        if !newly.isEmpty { garageGoals = goals }
        return newly
    }

    var isBusy: Bool { activity != .idle }
    var allHintsShown: Bool { hintsShown >= level.hints.count }
    var isStarterCode: Bool { code == level.starterCode }
    var isQuiz: Bool { level.type.isQuiz }
    var isLongHaul: Bool { level.type == .longHaul }
    var steps: [LongHaulStep] { level.steps ?? [] }
    /// The step in play (1-based); `steps.count + 1` once all pass.
    var currentStep: Int { stepsPassed + 1 }

    /// How many leading steps have every check passing.
    static func stepsPassed(_ checks: [CheckResult], stepCount: Int) -> Int {
        var passed = 0
        for step in 1...max(stepCount, 1) {
            let these = checks.filter { ($0.step ?? 1) == step }
            guard !these.isEmpty, these.allSatisfy(\.passed) else { break }
            passed = step
        }
        return passed
    }

    var score: StarScore {
        StarScore(passed: true, hintsUsed: hintsShown, solutionShown: solutionShown,
                  checkAttempts: isQuiz ? quiz.attempts : checkAttempts, par: level.par,
                  attemptNoun: isQuiz ? "answer" : "check")
    }

    /// The run failed: it timed out, was killed, or exited non-zero.
    static func failed(_ result: ShellRunResult) -> Bool {
        result.status != .ok || result.exitCode != 0
    }

    // MARK: Run and Check

    func run() { start(check: false) }
    func check() {
        guard garageReady else { return }
        start(check: true)
    }

    private func start(check: Bool) {
        task?.cancel()
        task = Task { await perform(check: check) }
    }

    /// Runs the code in the sandbox (and, for Check, the level's checks) and updates the output.
    func perform(check: Bool) async {
        guard let engine else {
            runError = engineError ?? "The shell engine isn't available."
            result = nil
            outputTab = .terminal
            return
        }
        generation += 1
        let thisRun = generation
        activity = check ? .checking : .running
        defer { if generation == thisRun { activity = .idle } }

        if terminal == nil { inspect() }
        var job = level.job(code: code, check: check)
        job.captureFiles = true
        job.trace = traceOn && !check
        if let terminal {
            // A terminal level's Check replays the commands that finished, in a fresh sandbox,
            // and gives the checks the whole history.
            job.code = TerminalSession.replayScript(terminal.completedCommands)
            job.args = []
            job.history = terminal.history.map(\.command)
        }
        let result: ShellRunResult
        do {
            result = try await engine.run(job)
        } catch is CancellationError {
            return
        } catch {
            guard generation == thisRun else { return }
            runError = error.localizedDescription
            self.result = nil
            outputTab = .terminal
            return
        }
        guard !Task.isCancelled, generation == thisRun else { return }
        apply(result, check: check)
    }

    /// Inspects the code in the editor (in the background; the Inspection tab shows it).
    func inspect() {
        guard let engine else { return }
        let code = self.code, shell = level.shell
        inspectTask?.cancel()
        inspecting = true
        inspectTask = Task {
            let result = try? await engine.run(Inspection.job(code: code, shell: shell))
            guard !Task.isCancelled else { return }
            inspection = result.map { Inspection.parse($0, shell: shell) }
            inspecting = false
        }
    }

    /// Waits for the inspection (for tests).
    func waitForInspection() async { await inspectTask?.value }

    /// Shows a run's result and, for a Check, scores it. (Separate from `perform` so tests
    /// can feed results in.)
    func apply(_ result: ShellRunResult, check: Bool) {
        self.result = result
        runError = result.status == .sandboxUnavailable || result.status == .runnerError ? result.message : nil
        lastRunWasCheck = check
        if let selected = selectedFile, !result.treeAfter.contains(where: { $0.path == selected }) { selectedFile = nil }
        if check {
            recordCheck(result.checks, runFailed: Self.failed(result), result: result)
            outputTab = .checks
        } else {
            recordRun(failed: Self.failed(result))
            outputTab = .terminal
        }
    }

    /// Notes a Run (free; it never costs a star).
    func recordRun(failed: Bool) {
        runCount += 1
        if failed { hadErrorThisAttempt = true }
    }

    /// Records a press of Check and its results. A pass records the clear.
    func recordCheck(_ results: [CheckResult], runFailed: Bool = false, result: ShellRunResult? = nil) {
        checkAttempts += 1
        model?.recordCheck()
        checks = results
        defer { checkResultsVersion += 1 }
        if isLongHaul {
            let before = stepsPassed
            stepsPassed = Self.stepsPassed(results, stepCount: steps.count)
            stepJustCleared = stepsPassed > before && stepsPassed < steps.count ? stepsPassed : nil
        }
        let passed = !results.isEmpty && results.allSatisfy { $0.passed && $0.internal != true }
        if passed, let model {
            let score = self.score
            let outcome = model.recordClear(level: level, score: score, code: code, runResult: result)
            completion = Completion(score: score, outcome: outcome)
        }
    }

    /// Stops a run in progress (the engine kills the shell and everything it started).
    func cancel() {
        terminal?.interrupt()
        task?.cancel()
        task = nil
        quizTask?.cancel()
        quizRunning = nil
        generation += 1
        activity = .idle
    }

    // MARK: Quiz

    /// Picks a choice for the current question (before it is answered).
    func select(_ choice: Int) {
        guard !quiz.currentSolved, !quiz.wrongChoices(quiz.index).contains(choice) else { return }
        quiz.selection = choice
    }

    /// Locks in the selected choice. A right answer to a Predict question runs its code in the
    /// level's shell, in the sandbox, so the real output appears next to the prediction.
    func lockInAnswer() {
        let question = quiz.index
        let outcome = quiz.lockIn()
        guard outcome != .ignored else { return }
        model?.recordCheck()
        if outcome == .right { runQuizCode(question) }
    }

    func nextQuestion() { quiz.next() }
    func goToQuestion(_ index: Int) { quiz.go(to: index) }

    /// Records the clear once every question is answered.
    func finishQuiz() {
        guard quiz.finished, completion == nil, let model else { return }
        let score = self.score
        let outcome = model.recordClear(level: level, score: score)
        completion = Completion(score: score, outcome: outcome)
    }

    private func runQuizCode(_ question: Int) {
        let q = quiz.questions[question]
        guard q.runsCode, let code = q.code, quizOutputs[question] == nil else { return }
        guard let engine else {
            quizErrors[question] = engineError ?? "The shell engine isn't available."
            return
        }
        quizRunning = question
        let job = level.job(code: code, check: false)
        quizTask = Task {
            do {
                let result = try await engine.run(job)
                guard !Task.isCancelled else { return }
                quizOutputs[question] = result
            } catch {
                guard !Task.isCancelled else { return }
                quizErrors[question] = error.localizedDescription
            }
            if quizRunning == question { quizRunning = nil }
        }
    }

    /// Waits for a Predict question's run (for tests).
    func waitForQuizRun() async { await quizTask?.value }
    /// Waits for the current Run or Check (for tests).
    func waitForRun() async { await task?.value }

    // MARK: Help

    func showHint() {
        guard !allHintsShown else { return }
        hintsShown += 1
    }

    /// Shows the solution (or, on a quiz, marks the right answers). Caps this attempt at one star.
    func showSolution() {
        hintsShown = level.hints.count
        solutionShown = true
    }

    /// Puts the starter code back. Hints and checks used so far still count.
    func reset() {
        code = level.starterCode
    }

    /// Starts the level over for a better score: starter code, no hints, no checks used.
    func replay() {
        cancel()
        code = level.starterCode
        result = nil
        runError = nil
        checks = []
        stepsPassed = 0
        stepJustCleared = nil
        hintsShown = 0
        solutionShown = false
        checkAttempts = 0
        runCount = 0
        hadErrorThisAttempt = false
        completion = nil
        outputTab = .terminal
        quiz = QuizProgress(questions: level.quiz ?? [])
        quizOutputs = [:]
        quizErrors = [:]
        terminal?.reset()
    }
}
