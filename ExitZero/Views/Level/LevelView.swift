import AppKit
import SwiftUI

/// A level: the briefing on the left; on the right, the editor with its output underneath, or
/// the quiz for Briefing and Predict levels. (Ported from Sample Space.)
struct LevelView: View {
    let level: Level
    @Environment(GameModel.self) private var model
    @Environment(\.codeFontSize) private var codeFontSize
    @State private var confirmReset = false
    @State private var confirmSolution = false

    var body: some View {
        let session = model.session(for: level)
        ZStack {
            SkyView(animated: false)
            HSplitView {
                LessonView(level: level, leg: model.leg(containing: level), session: session)
                    .frame(minWidth: 300, idealWidth: 400, maxWidth: 560)
                    .background(.ultraThinMaterial)

                Group {
                    if session.isQuiz {
                        QuizView(session: session, onShowSolution: { confirmSolution = true })
                    } else if let terminal = session.terminal {
                        terminalWorkspace(session, terminal: terminal)
                    } else if session.isGarage {
                        VStack(spacing: 0) {
                            GarageStageBar(session: session)
                            Divider()
                            if session.garageStage == .tool {
                                GarageToolStage(session: session)
                            } else {
                                codeWorkspace(session)
                            }
                        }
                    } else {
                        codeWorkspace(session)
                    }
                }
                .frame(minWidth: 480)
            }
            if let completion = session.completion {
                CompletionCard(level: level, completion: completion, next: model.nextLevel(after: level),
                               onNext: { next in
                                   session.completion = nil
                                   model.replaceTop(with: next)
                               },
                               onMap: {
                                   session.completion = nil
                                   model.path.removeAll()
                               },
                               onReplay: { session.replay() },
                               onStay: { session.completion = nil })
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
        .animation(.spring(duration: 0.35), value: session.completion)
        .navigationTitle(level.title)
        .navigationSubtitle(model.leg(containing: level)?.name ?? "")
        .onAppear { if let terminal = session.terminal, terminal.state == .starting || terminal.state == .exited { terminal.start() } }
        .onDisappear {
            session.cancel()
            session.terminal?.stop()
        }
        .onChange(of: session.checkResultsVersion) { _, _ in checkFeedback(session) }
        .onChange(of: session.completion) { _, completion in
            guard let completion else { return }
            SoundEffects.play(completion.outcome.rankUp != nil ? .promotion : .levelCleared)
        }
        .confirmationDialog(session.isTerminal ? "Start the shell again?" : "Put the starter code back?",
                            isPresented: $confirmReset) {
            Button(session.isTerminal ? "Reset Shell" : "Reset Code", role: .destructive) {
                if let terminal = session.terminal { terminal.reset() } else { session.reset() }
            }
        } message: {
            Text(session.isTerminal ? "A fresh shell in a fresh copy of the files. Your command history is cleared."
                 : "Your code in the editor will be replaced. You can undo with ⌘Z.")
        }
        .confirmationDialog(session.isQuiz ? "Mark the right answers?" : "Show the solution?",
                            isPresented: $confirmSolution) {
            Button(session.isQuiz ? "Mark Answers" : "Show Solution") { session.showSolution() }
        } message: {
            Text("You can still finish the level, but this attempt will earn at most one star.")
        }
    }

    /// A sound, and for VoiceOver a spoken summary, when a Check's results arrive. A clear has
    /// its own sound (the completion card).
    private func checkFeedback(_ session: LevelSession) {
        guard session.completion == nil, !session.checks.isEmpty else { return }
        SoundEffects.play(session.stepJustCleared != nil ? .stepCleared
                          : session.checks.allSatisfy(\.passed) ? .checkPassed : .checkFailed)
        let passed = session.checks.filter(\.passed).count
        var text = "\(passed) of \(session.checks.count) checks passed."
        if let first = session.checks.first(where: { !$0.passed }) { text += " Next: \(first.label)" }
        NSAccessibility.post(element: NSApp.mainWindow as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text.replacingOccurrences(of: "`", with: ""),
                                        .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    private var bugReport: some View {
        Label {
            Text("**Breakdown:** this script is broken. Run it, read what the shell says (and what the "
                 + "Inspection tab says), and fix it. Reset brings the broken version back.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "wrench.and.screwdriver.fill").foregroundStyle(Theme.fail)
        }
        .font(.callout)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.fail.opacity(0.1))
    }

    private var finderBar: some View {
        Label {
            Text("**Finder Translate:** the lesson shows someone doing this in Finder. Write the commands that do the same.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "macwindow").foregroundStyle(Theme.accent)
        }
        .font(.callout)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.1))
    }

    private func codeWorkspace(_ session: LevelSession) -> some View {
        VSplitView {
            VStack(spacing: 0) {
                actionBar(session)
                Divider()
                if level.type == .breakdown { bugReport }
                if level.type == .finderTranslate { finderBar }
                if session.isLongHaul {
                    LongHaulStepBar(session: session)
                    Divider()
                }
                CodeEditor(text: Bindable(session).code, shell: level.shell, fontSize: codeFontSize)
            }
            .frame(minHeight: 200, idealHeight: 360)

            OutputPanel(session: session)
                .frame(minHeight: 160, idealHeight: 280)
        }
    }

    private func terminalWorkspace(_ session: LevelSession, terminal: TerminalSession) -> some View {
        VSplitView {
            VStack(spacing: 0) {
                actionBar(session)
                Divider()
                TerminalPane(terminal: terminal)
                    .onKeyPress(keys: ["c"]) { press in
                        guard press.modifiers.contains(.control) else { return .ignored }
                        terminal.interrupt()
                        return .handled
                    }
            }
            .frame(minHeight: 220, idealHeight: 420)

            OutputPanel(session: session)
                .frame(minHeight: 140, idealHeight: 220)
        }
    }

    private func actionBar(_ session: LevelSession) -> some View {
        HStack(spacing: 8) {
            if let terminal = session.terminal {
                Button { terminal.interrupt() } label: {
                    Label("Ctrl-C", systemImage: "stop.fill")
                }
                .keyboardShortcut(".", modifiers: .command)
                .disabled(terminal.state != .running)
                .help("Stop the command that's running (Ctrl-C or ⌘.)")
            } else if session.isBusy {
                Button { session.cancel() } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .keyboardShortcut(".", modifiers: .command)
                .help("Stop the script (⌘.)")
            } else {
                Button { session.run() } label: {
                    Label("Run", systemImage: "play.fill")
                }
                .keyboardShortcut(.return, modifiers: .command)
                .help("Run your script in the sandbox without checking it (⌘↩). Running is free.")
            }

            Button { session.check() } label: {
                Label("Check", systemImage: "checkmark.seal")
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return, modifiers: [.command, .shift])
            .disabled(session.isBusy || session.terminal?.state == .running || !session.garageReady)
            .help(session.isTerminal
                  ? "Check what you've done (⇧⌘↩): your commands are replayed in a fresh copy and checked. Each Check counts toward par."
                  : "Run your script and check it (⇧⌘↩). Each Check counts toward par.")

            Divider().frame(height: 18)

            if session.allHintsShown, !session.solutionShown, !level.hints.isEmpty {
                Button { confirmSolution = true } label: {
                    Label("Solution", systemImage: "key")
                }
                .help("Show the reference solution")
            } else {
                Button { session.showHint() } label: {
                    Label(hintTitle(session), systemImage: "lightbulb")
                }
                .disabled(session.allHintsShown)
                .help("Reveal the next hint. Finishing without hints earns a star.")
            }

            Button { confirmReset = true } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
            }
            .disabled(session.isTerminal ? false : session.isStarterCode)
            .help(level.type == .breakdown ? "Put the broken script back" : "Put the starter code back")

            Spacer()

            attemptStatus(session)
        }
        .controlSize(.regular)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.black.opacity(0.3))
    }

    private func hintTitle(_ session: LevelSession) -> String {
        level.hints.isEmpty ? "No hints" : "Hint \(min(session.hintsShown + 1, level.hints.count))/\(level.hints.count)"
    }

    private func attemptStatus(_ session: LevelSession) -> some View {
        HStack(spacing: 10) {
            Label(level.shell.displayName, systemImage: "terminal")
                .help("This level's shell")
            Label("\(session.checkAttempts)/\(level.par)", systemImage: "checkmark.seal")
                .help("Checks used / par. Passing within par earns a star.")
                .foregroundStyle(session.checkAttempts > level.par ? Theme.warn : .secondary)
            if let best = model.bestStars(level.id) {
                StarRow(count: best, size: 11)
                    .help("Your best for this level")
            }
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(.secondary)
    }
}
