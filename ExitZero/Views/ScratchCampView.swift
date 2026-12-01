import AppKit
import SwiftUI

/// The Scratch Camp screen: a terminal and a script editor side by side, on a copy of a folder of
/// your own. Unscored: no checks, no miles.
struct ScratchCampView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        let camp = model.scratchCamp
        @Bindable var bindable = camp
        VStack(spacing: 0) {
            header(camp, shell: $bindable.shell)
            Divider()
            HSplitView {
                VStack(spacing: 0) {
                    HStack {
                        Label("Shell", systemImage: "terminal").font(.headline).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button { camp.terminal.interrupt() } label: { Label("Ctrl-C", systemImage: "stop.fill") }
                            .disabled(camp.terminal.state != .running)
                        Button { camp.restartTerminal() } label: { Label("Fresh Copy", systemImage: "arrow.counterclockwise") }
                            .help("Start a new shell on a fresh copy of the folder")
                    }
                    .padding(8)
                    .background(.black.opacity(0.3))
                    TerminalPane(terminal: camp.terminal)
                        .onKeyPress(keys: ["c"]) { press in
                            guard press.modifiers.contains(.control) else { return .ignored }
                            camp.terminal.interrupt()
                            return .handled
                        }
                }
                .frame(minWidth: 360)
                VSplitView {
                    VStack(spacing: 0) {
                        HStack {
                            Label("Script", systemImage: "doc.text").font(.headline).accessibilityAddTraits(.isHeader)
                            Spacer()
                            if camp.running {
                                Button { camp.stop() } label: { Label("Stop", systemImage: "stop.fill") }
                                    .keyboardShortcut(".", modifiers: .command)
                            } else {
                                Button { camp.run() } label: { Label("Run", systemImage: "play.fill") }
                                    .keyboardShortcut(.return, modifiers: .command)
                                    .help("Run the script in the sandbox, on a fresh copy of the folder (⌘↩)")
                            }
                        }
                        .padding(8)
                        .background(.black.opacity(0.3))
                        CodeEditor(text: $bindable.code, shell: camp.shell, fontSize: codeFontSize)
                    }
                    .frame(minHeight: 180)
                    output(camp)
                        .frame(minHeight: 120)
                }
                .frame(minWidth: 360)
            }
        }
        .background(SkyView(animated: false))
        .navigationTitle("Scratch Camp")
        .onAppear {
            if camp.terminal.state == .starting || camp.terminal.state == .exited { camp.terminal.start() }
        }
    }

    private func header(_ camp: ScratchCamp, shell: Binding<ShellKind>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Text("Scratch Camp").font(Theme.titleFont)
                Picker("Shell", selection: shell) {
                    Text("Bash 5").tag(ShellKind.bash)
                    Text("Bash 3.2").tag(ShellKind.bash3)
                    Text("zsh").tag(ShellKind.zsh)
                }
                .pickerStyle(.segmented)
                .fixedSize()
                Spacer()
                Button { choose(camp) } label: { Label("Choose a Folder…", systemImage: "folder") }
                if camp.folder != nil {
                    Button { camp.choose(nil) } label: { Label("Empty Folder", systemImage: "xmark.circle") }
                }
            }
            Group {
                if let folder = camp.folder {
                    Text("Working on a copy of **\(folder.path)** (\(camp.folderSummary ?? "")). The copy is fresh every time the shell starts or the script runs; the original is never touched.")
                } else {
                    Text("Working in an empty folder. Choose a folder to work on a copy of your own files; the original is never touched.")
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            if let error = camp.folderError {
                Label(error, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(Theme.warn)
            }
            Text("Unscored. Same sandbox as the levels: no network, nothing written outside the copy, and macOS commands like `open` and `say` are stand-ins.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial)
    }

    private func output(_ camp: ScratchCamp) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let error = camp.runError {
                    Text(error).foregroundStyle(Theme.fail)
                } else if let result = camp.result {
                    if !result.stdout.isEmpty {
                        Text(result.stdout).font(Theme.code(codeFontSize)).textSelection(.enabled)
                    }
                    if !result.stderr.isEmpty {
                        Text(result.stderr).font(Theme.code(codeFontSize)).foregroundStyle(Theme.fail).textSelection(.enabled)
                    }
                    Text(summary(result)).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(camp.running ? "Running…" : "Output appears here.").foregroundStyle(.secondary)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.editorBackground)
    }

    private func summary(_ result: ShellRunResult) -> String {
        switch result.status {
        case .ok: "Exit status \(result.exitCode ?? 0), in \(String(format: "%.1f", result.duration)) s."
        default: result.message ?? "The run didn't finish."
        }
    }

    private func choose(_ camp: ScratchCamp) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Use a Copy"
        panel.message = "Choose a folder. Exit Zero works on a copy of it, in the sandbox."
        if panel.runModal() == .OK { camp.choose(panel.url) }
    }
}
