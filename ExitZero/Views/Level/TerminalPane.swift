import SwiftUI

/// A terminal level's live prompt: the transcript, then a prompt line to type at. Return runs
/// the line, ↑/↓ walk the history, Ctrl-C stops the running command.
struct TerminalPane: View {
    @Bindable var terminal: TerminalSession
    @Environment(\.codeFontSize) private var codeFontSize
    @FocusState private var focused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(terminal.entries) { entry in
                        line(entry).id(entry.id)
                    }
                    promptLine.id("prompt")
                }
                .font(Theme.code(codeFontSize))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            .background(Theme.editorBackground)
            .onChange(of: terminal.entries) { _, _ in proxy.scrollTo("prompt", anchor: .bottom) }
            .onTapGesture { focused = true }
        }
        .onAppear { focused = true }
    }

    @ViewBuilder private func line(_ entry: TerminalSession.Entry) -> some View {
        switch entry.kind {
        case .command(let prompt):
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(prompt).foregroundStyle(Theme.accent)
                Text(entry.text).foregroundStyle(Theme.codeText)
            }
        case .output:
            Text(TerminalText.display(entry.text)).foregroundStyle(Theme.codeText)
                .fixedSize(horizontal: false, vertical: true)
        case .error:
            Text(TerminalText.display(entry.text)).foregroundStyle(Theme.fail)
                .fixedSize(horizontal: false, vertical: true)
        case .note:
            Label(entry.text, systemImage: "info.circle")
                .font(.callout)
                .foregroundStyle(Theme.warn)
        }
    }

    @ViewBuilder private var promptLine: some View {
        switch terminal.state {
        case .starting:
            HStack(spacing: 6) { ProgressView().controlSize(.small); Text("Starting a sandboxed \(terminal.shell.displayName)…") }
                .foregroundStyle(.secondary)
        case .exited:
            EmptyView()
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.fail)
        case .ready, .running:
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(terminal.prompt).foregroundStyle(Theme.accent)
                if terminal.state == .running {
                    ProgressView().controlSize(.mini)
                    Text("running… (Ctrl-C to stop)").font(.caption).foregroundStyle(.secondary)
                } else {
                    TextField("", text: $terminal.input)
                        .textFieldStyle(.plain)
                        .foregroundStyle(Theme.codeText)
                        .focused($focused)
                        .autocorrectionDisabled()
                        .onSubmit { terminal.submit(); focused = true }
                        .onKeyPress(.upArrow) { terminal.historyUp(); return .handled }
                        .onKeyPress(.downArrow) { terminal.historyDown(); return .handled }
                        .accessibilityLabel("Command prompt")
                }
            }
        }
    }
}
