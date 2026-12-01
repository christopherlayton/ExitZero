import AppKit
import SwiftUI

/// The bottom-right pane: what the last run did. **Terminal** (stdout and stderr in the order
/// they arrived, stderr in red, the exit status, and a tip under errors we recognise),
/// **Files** (the work folder before and after, with new, changed and deleted files coloured,
/// and a viewer), **Trace** (each command as the shell ran it, when Trace is on) and **Checks**.
struct OutputPanel: View {
    @Bindable var session: LevelSession

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Picker("Output", selection: $session.outputTab) {
                    Text("Terminal").tag(LevelSession.OutputTab.terminal)
                    Text(filesTitle).tag(LevelSession.OutputTab.files)
                    Text("Trace").tag(LevelSession.OutputTab.trace)
                    if !session.isTerminal {
                        Text(inspectionTitle).tag(LevelSession.OutputTab.inspection)
                    }
                    if !session.level.checkCode.isEmpty {
                        Text(checksTitle).tag(LevelSession.OutputTab.checks)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                status
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.black.opacity(0.25))

            Group {
                switch session.outputTab {
                case .terminal: TerminalView(session: session)
                case .files: FilesView(session: session)
                case .trace: TraceView(session: session)
                case .inspection: InspectionView(session: session)
                case .checks: ChecksView(session: session)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.editorBackground.opacity(0.95))
    }

    private var filesTitle: String {
        guard let result = session.result else { return "Files" }
        let changed = FileChange.compare(before: result.treeBefore, after: result.treeAfter)
            .filter { $0.status != .unchanged }.count
        return changed == 0 ? "Files" : "Files (\(changed))"
    }

    private var inspectionTitle: String {
        guard let inspection = session.inspection, !session.inspecting else { return "Inspection" }
        return inspection.findings.isEmpty ? "Inspection ✓" : "Inspection (\(inspection.findings.count))"
    }

    private var checksTitle: String {
        guard !session.checks.isEmpty else { return "Checks" }
        let passed = session.checks.filter(\.passed).count
        return "Checks \(passed)/\(session.checks.count)"
    }

    @ViewBuilder private var status: some View {
        switch session.activity {
        case .running, .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(session.activity == .checking ? "Checking…" : "Running…")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        case .idle:
            if let result = session.result { ExitBadge(result: result) }
        }
    }
}

/// The exit status as a badge: green 0, red anything else, or what stopped the run.
struct ExitBadge: View {
    let result: ShellRunResult

    var body: some View {
        let (text, symbol, color) = describe
        Label(text, systemImage: symbol)
            .font(.caption.weight(.semibold).monospacedDigit())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
            .help(help)
    }

    private var describe: (String, String, Color) {
        switch result.status {
        case .ok:
            let code = result.exitCode ?? 0
            return ("exit \(code)", code == 0 ? "checkmark.circle.fill" : "xmark.octagon.fill",
                    code == 0 ? Theme.pass : Theme.fail)
        case .timeout: return ("timed out", "hourglass", Theme.warn)
        case .killed: return ("killed (signal \(result.signal ?? 0))", "bolt.slash.fill", Theme.fail)
        case .sandboxUnavailable: return ("no sandbox", "lock.trianglebadge.exclamationmark", Theme.fail)
        case .runnerError: return ("couldn't run", "exclamationmark.triangle.fill", Theme.fail)
        }
    }

    private var help: String {
        let time = result.duration.formatted(.number.precision(.fractionLength(2)))
        switch result.status {
        case .ok: return "The script's exit status. 0 means success; anything else means something failed. Ran in \(time) s."
        default: return result.message ?? ""
        }
    }
}

// MARK: - Terminal

private struct TerminalView: View {
    let session: LevelSession

    var body: some View {
        if let error = session.runError {
            placeholder(error, symbol: "exclamationmark.triangle")
        } else if let result = session.result {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    TerminalText(result: result, shell: session.level.shell)
                    if let message = result.message {
                        Label(message, systemImage: "hourglass").foregroundStyle(Theme.warn).font(.callout)
                    }
                    if result.stdoutTruncated || result.stderrTruncated {
                        Label("The output was very long, so only the first part is shown "
                              + "(\(result.stdoutBytes.formatted(.byteCount(style: .file))) in all).",
                              systemImage: "scissors")
                            .font(.callout).foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            .defaultScrollAnchor(.bottom)
        } else {
            placeholder(session.isTerminal
                        ? "Press **Check** when you're done: your commands are replayed in a fresh copy of the files, "
                            + "and what they printed then appears here."
                        : "Press **Run** (⌘↩) to run your script in a sandboxed \(session.level.shell.displayName). "
                            + "What it prints appears here.", symbol: "terminal")
        }
    }
}

/// A run's output as a terminal would show it: stdout and stderr in the order they arrived,
/// stderr in red, with a tip under each error line we recognise.
struct TerminalText: View {
    @Environment(\.codeFontSize) private var codeFontSize
    let result: ShellRunResult
    let shell: ShellKind

    var body: some View {
        let chunks = result.interleaved.isEmpty && !(result.stdout + result.stderr).isEmpty
            ? [ShellRunResult.Chunk(stream: .out, text: result.stdout), ShellRunResult.Chunk(stream: .err, text: result.stderr)]
            : result.interleaved
        VStack(alignment: .leading, spacing: 4) {
            if chunks.allSatisfy(\.text.isEmpty) {
                Text("(no output)").font(Theme.code(codeFontSize)).foregroundStyle(.secondary)
            }
            ForEach(Array(chunks.enumerated()), id: \.offset) { _, chunk in
                Text(Self.display(chunk.text))
                    .font(Theme.code(codeFontSize))
                    .foregroundStyle(chunk.stream == .err ? Theme.fail : Theme.codeText)
                    .fixedSize(horizontal: false, vertical: true)
                if chunk.stream == .err {
                    ForEach(tips(chunk.text), id: \.self) { tip in
                        Label {
                            Text(AttributedString.inlineMarkdown(tip)).fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "lightbulb.fill").foregroundStyle(Theme.gold)
                        }
                        .font(.callout)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.gold.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    /// The text as a terminal would show it: without the final newline, and with `man`'s
    /// overstrike bold (`N\bN`) and underline (`_\bN`) reduced to the plain letter.
    static func display(_ text: String) -> String {
        var out = text.hasSuffix("\n") ? String(text.dropLast()) : text
        guard out.contains("\u{8}") else { return out }
        var chars: [Character] = []
        for c in out {
            if c == "\u{8}" { if !chars.isEmpty { chars.removeLast() } } else { chars.append(c) }
        }
        out = String(chars)
        return out
    }

    /// One tip per different error in the chunk.
    private func tips(_ text: String) -> [String] {
        var seen: [String] = []
        for line in text.split(separator: "\n") {
            if let tip = ErrorExplainer.explain(String(line), shell: shell), !seen.contains(tip) { seen.append(tip) }
        }
        return seen
    }
}

// MARK: - Files

private struct FilesView: View {
    @Bindable var session: LevelSession
    @Environment(\.codeFontSize) private var codeFontSize
    @State private var changesOnly = true

    var body: some View {
        if let result = session.result {
            let all = FileChange.compare(before: result.treeBefore, after: result.treeAfter)
            let shown = changesOnly ? FileChange.changesWithFolders(all) : all
            HSplitView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Toggle("Changes only", isOn: $changesOnly).toggleStyle(.checkbox)
                        Spacer()
                        legend
                    }
                    .font(.caption)
                    .padding(8)
                    Divider()
                    if shown.isEmpty {
                        placeholder(all.isEmpty ? "The folder is empty." : "Nothing changed.", symbol: "folder")
                    } else {
                        List(shown, selection: $session.selectedFile) { change in
                            FileRow(change: change).tag(change.path)
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
                .frame(minWidth: 220, idealWidth: 300)

                viewer(result: result, changes: all)
                    .frame(minWidth: 200, maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            placeholder("After a run, the script's folder appears here: what it held before and after, "
                        + "with new, changed and deleted files marked.", symbol: "folder")
        }
    }

    private var legend: some View {
        HStack(spacing: 8) {
            ForEach([FileChange.Status.new, .changed, .deleted], id: \.self) { status in
                Label(status.rawValue, systemImage: "circle.fill")
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(FileRow.color(status))
                    .imageScale(.small)
            }
        }
    }

    @ViewBuilder private func viewer(result: ShellRunResult, changes: [FileChange]) -> some View {
        if let path = session.selectedFile, let change = changes.first(where: { $0.path == path }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(change.path).font(.headline).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Text("\(change.mode)  \(change.type == .file ? change.size.formatted(.byteCount(style: .file)) : change.type.rawValue)")
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                Divider()
                if change.status == .deleted {
                    placeholder("This was deleted by the script.", symbol: "trash")
                } else if change.type == .dir {
                    placeholder("A folder.", symbol: "folder")
                } else if let text = result.files[change.path] {
                    ScrollView([.vertical, .horizontal]) {
                        Text(text.isEmpty ? "(empty file)" : text)
                            .font(Theme.code(codeFontSize))
                            .foregroundStyle(text.isEmpty ? .secondary : Theme.codeText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    placeholder("This file is too large or isn't text, so it isn't shown.", symbol: "doc")
                }
            }
            .padding(10)
        } else {
            placeholder("Choose a file to see what's in it.", symbol: "doc.text.magnifyingglass")
        }
    }
}

private struct FileRow: View {
    let change: FileChange

    static func color(_ status: FileChange.Status) -> Color {
        switch status {
        case .new: Theme.pass
        case .changed: Theme.warn
        case .deleted: Theme.fail
        case .unchanged: Theme.codeText
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: change.type == .dir ? "folder.fill" : (change.type == .link ? "link" : "doc"))
                .foregroundStyle(change.type == .dir ? Theme.accent : .secondary)
                .frame(width: 16)
            Text(change.name.replacingOccurrences(of: "\n", with: "⏎"))
                .strikethrough(change.status == .deleted)
                .foregroundStyle(Self.color(change.status))
                .lineLimit(1)
            Spacer()
            if change.status != .unchanged {
                Text(change.status.rawValue)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Self.color(change.status))
            }
        }
        .padding(.leading, CGFloat(change.depth) * 14)
        .font(.system(.callout, design: .monospaced))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(change.path), \(change.type == .dir ? "folder" : "file"), \(change.status.rawValue)")
    }
}

// MARK: - Trace

private struct TraceView: View {
    @Bindable var session: LevelSession
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Toggle("Record a trace when I press Run", isOn: $session.traceOn).toggleStyle(.checkbox)
                Spacer()
                Text("Like `set -x`: each command as the shell ran it, after expansion.")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            .padding(8)
            Divider()
            if let trace = session.result?.trace, !trace.isEmpty {
                ScrollView([.vertical, .horizontal]) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(trace.enumerated()), id: \.offset) { _, line in
                            Text(line).font(Theme.code(codeFontSize)).foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                }
            } else {
                placeholder(session.traceOn ? "Press **Run** to record a trace." :
                                "Turn on the trace above, then press **Run**, to see each command "
                                + "with its variables and wildcards already filled in.",
                            symbol: "list.bullet.indent")
            }
        }
    }
}

// MARK: - Inspection

private struct InspectionView: View {
    let session: LevelSession

    var body: some View {
        if session.inspecting {
            HStack { ProgressView().controlSize(.small); Text("Inspecting…") }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let inspection = session.inspection {
            if let problem = inspection.problem {
                placeholder(problem, symbol: "exclamationmark.triangle")
            } else if inspection.findings.isEmpty {
                placeholder(inspection.shell == .zsh
                            ? "zsh can read every line of this script. (ShellCheck doesn't understand zsh, so that's all "
                                + "that's checked for zsh code.)"
                            : "**Clean inspection.** ShellCheck found nothing to point out.",
                            symbol: "checkmark.seal")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(inspection.shell == .zsh ? "zsh couldn't read the script:"
                             : "ShellCheck reads your script without running it and points out likely bugs. "
                                + "These don't stop a Check, but they're worth fixing.")
                            .font(.callout).foregroundStyle(.secondary)
                        ForEach(inspection.findings) { finding in FindingRow(finding: finding) }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                }
            }
        } else {
            placeholder("Press **Run** or **Check** and your script is also inspected by "
                        + (session.level.shell == .zsh ? "zsh's syntax check." : "ShellCheck, which reads code for likely bugs."),
                        symbol: "magnifyingglass")
        }
    }
}

private struct FindingRow: View {
    let finding: Inspection.Finding

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: finding.level == .error ? "xmark.octagon.fill"
                  : finding.level == .warning ? "exclamationmark.triangle.fill" : "info.circle.fill")
                .foregroundStyle(finding.level == .error ? Theme.fail : finding.level == .warning ? Theme.warn : Theme.accent)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("Line \(finding.line)").font(.caption.monospacedDigit().weight(.semibold))
                    if let link = finding.link {
                        Link("SC\(finding.code)", destination: link).font(.caption.monospacedDigit())
                    }
                }
                Text(AttributedString.inlineMarkdown(finding.plainReason ?? finding.message))
                    .fixedSize(horizontal: false, vertical: true)
                if finding.plainReason != nil {
                    Text(finding.message).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Checks

private struct ChecksView: View {
    let session: LevelSession

    var body: some View {
        if session.checks.isEmpty {
            placeholder("Press **Check** (⇧⌘↩) when you think you've got it. Run is free; "
                        + "each Check counts toward this level's par of \(session.level.par).",
                        symbol: "checklist")
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    summary
                    ForEach(Array(session.checks.enumerated()), id: \.offset) { _, check in
                        CheckRow(check: check)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder private var summary: some View {
        let passed = session.checks.filter(\.passed).count
        let total = session.checks.count
        if passed == total {
            Label("All \(total) checks passed. Exit zero!", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(Theme.pass)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Label("\(passed) of \(total) checks passed", systemImage: "scope")
                    .font(.headline)
                if let result = session.result, result.status != .ok {
                    Text("Your script didn't finish, so some checks may fail only because of that. "
                         + "The Terminal tab shows what happened.")
                        .font(.callout)
                        .foregroundStyle(Theme.warn)
                }
                if session.checks.contains(where: { $0.internal == true }) {
                    Text("A check marked ⚠︎ broke by itself: that's a problem with the level, not your script.")
                        .font(.callout)
                        .foregroundStyle(Theme.warn)
                }
            }
        }
    }
}

private struct CheckRow: View {
    let check: CheckResult

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .accessibilityLabel(check.passed ? "Passed" : (check.internal == true ? "Broken check" : "Not yet"))
            VStack(alignment: .leading, spacing: 3) {
                Text(AttributedString.inlineMarkdown(check.label))
                    .fontWeight(.medium)
                if !check.passed, let message = check.message {
                    Text(message)
                        .font(.system(.callout, design: message.contains("\n") ? .monospaced : .default))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .textSelection(.enabled)
    }

    private var symbol: String {
        check.passed ? "checkmark.circle.fill" : (check.internal == true ? "exclamationmark.triangle.fill" : "xmark.circle.fill")
    }

    private var color: Color {
        check.passed ? Theme.pass : (check.internal == true ? Theme.warn : Theme.fail)
    }
}

// MARK: - Shared

func placeholder(_ text: String, symbol: String) -> some View {
    VStack(spacing: 10) {
        Image(systemName: symbol).font(.title).foregroundStyle(Theme.accent.opacity(0.7))
        Text(AttributedString.inlineMarkdown(text))
            .multilineTextAlignment(.center)
            .foregroundStyle(.secondary)
            .frame(maxWidth: 380)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
}
