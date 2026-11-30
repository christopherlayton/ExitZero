import Foundation
import Observation

/// One check's result, as the level screen shows it. Step 2's `checks.zsh` reports these
/// (label, pass/fail, an optional message, the Long Haul step, and whether the check itself
/// broke, which means a broken level rather than a learner mistake).
struct CheckResult: Hashable, Sendable, Decodable {
    var label: String
    var passed: Bool
    var message: String? = nil
    var step: Int? = nil
    var `internal`: Bool? = nil
}

/// The working state of one level: the learner's code and the attempt counters that decide the
/// stars, plus quiz answers (Briefing, Predict) and Long Haul steps.
///
/// Ported from Sample Space with the R engine taken out: running code arrives with the shell
/// engine (Step 2) and the level screen (Step 4), which will call `recordCheck(_:)` with each
/// Check's results. Everything here is plain state, so it can be tested without a shell.
@MainActor @Observable
final class LevelSession {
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

    // Last Check
    private(set) var checks: [CheckResult] = []
    /// Bumped each time a Check's results arrive (for sounds and VoiceOver announcements).
    private(set) var checkResultsVersion = 0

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

    init(level: Level, draft: String? = nil) {
        self.level = level
        self.code = draft ?? level.starterCode
        quiz = QuizProgress(questions: level.quiz ?? [])
    }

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

    // MARK: Runs and Checks

    /// Notes a Run (free; it never costs a star).
    func recordRun(failed: Bool) {
        runCount += 1
        if failed { hadErrorThisAttempt = true }
    }

    /// Records a press of Check and its results. A pass records the clear.
    func recordCheck(_ results: [CheckResult], runFailed: Bool = false) {
        checkAttempts += 1
        model?.recordCheck()
        if runFailed { hadErrorThisAttempt = true }
        checks = results
        defer { checkResultsVersion += 1 }
        if isLongHaul {
            let before = stepsPassed
            stepsPassed = Self.stepsPassed(results, stepCount: steps.count)
            stepJustCleared = stepsPassed > before && stepsPassed < steps.count ? stepsPassed : nil
        }
        let passed = !results.isEmpty && results.allSatisfy(\.passed)
        if passed, let model {
            let score = self.score
            let outcome = model.recordClear(level: level, score: score)
            completion = Completion(score: score, outcome: outcome)
        }
    }

    // MARK: Quiz

    /// Picks a choice for the current question (before it is answered).
    func select(_ choice: Int) {
        guard !quiz.currentSolved, !quiz.wrongChoices(quiz.index).contains(choice) else { return }
        quiz.selection = choice
    }

    /// Locks in the selected choice. (From Step 8, a right answer to a Predict question also
    /// runs its code in the sandboxed shell so the real output appears next to the prediction.)
    func lockInAnswer() {
        let result = quiz.lockIn()
        guard result != .ignored else { return }
        model?.recordCheck()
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

    // MARK: Help

    func showHint() {
        guard !allHintsShown else { return }
        hintsShown += 1
    }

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
        code = level.starterCode
        checks = []
        stepsPassed = 0
        stepJustCleared = nil
        hintsShown = 0
        solutionShown = false
        checkAttempts = 0
        runCount = 0
        hadErrorThisAttempt = false
        completion = nil
        quiz = QuizProgress(questions: level.quiz ?? [])
    }
}
