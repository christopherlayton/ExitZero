import SwiftUI

// Views for the Step 10 Garage tools.

// MARK: - Glob Garden

struct GlobGardenView: View {
    @Bindable var model: GlobGardenModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                TextField("*.jpg", text: $model.pattern)
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize + 1))
                    .autocorrectionDisabled()
                    .accessibilityLabel("Glob pattern")
                Picker("Shell", selection: $model.shell) {
                    Text("Bash").tag(ShellKind.bash)
                    Text("zsh").tag(ShellKind.zsh)
                }
                .pickerStyle(.segmented)
                .fixedSize()
                if model.shell == .bash {
                    Toggle("globstar", isOn: $model.globstar).toggleStyle(.checkbox)
                        .help("shopt -s globstar: lets ** reach into folders in Bash (zsh always does)")
                }
            }
            Text("The files in the garden (one per line; folders end in /). Matches light up, as the real "
                 + "\(model.shell == .zsh ? "zsh" : "Bash") finds them.")
                .font(.caption).foregroundStyle(.secondary)
            FlowLayout(spacing: 8) {
                ForEach(model.files.filter { !$0.isEmpty }, id: \.self) { file in
                    let lit = model.isMatch(file)
                    Label(file, systemImage: file.hasSuffix("/") ? "folder" : (lit ? "leaf.fill" : "leaf"))
                        .font(Theme.code(codeFontSize - 1))
                        .padding(.horizontal, 8).padding(.vertical, 5)
                        .background(lit ? Theme.pass.opacity(0.25) : Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(lit ? Theme.pass : .clear))
                        .accessibilityValue(lit ? "matched" : "")
                }
            }
            Text("\(model.matches.count) match\(model.matches.count == 1 ? "" : "es")")
                .font(.headline.monospacedDigit())
                .foregroundStyle(model.matches.isEmpty ? Theme.warn : Theme.pass)
            if let note = model.noMatchNote {
                Text(AttributedString.inlineMarkdown(note)).font(.callout).foregroundStyle(Theme.warn)
            }
            DisclosureGroup("Edit the files") {
                TextEditor(text: Binding(get: { model.files.joined(separator: "\n") },
                                         set: { model.files = $0.components(separatedBy: "\n") }))
                    .font(Theme.code(codeFontSize - 1))
                    .frame(height: 120)
                    .scrollContentBackground(.hidden)
                    .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 6))
            }
            Text(AttributedString.inlineMarkdown("Remember: `*` and `?` don't match a leading `.`; `[abc]` is one of a, b or c; "
                 + "`**` reaches into folders (zsh, or Bash with globstar)."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Permissions Panel

struct PermissionsPanelView: View {
    @Bindable var model: PermissionsPanelModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        let p = model.permissions
        VStack(alignment: .leading, spacing: 16) {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    Text("")
                    ForEach(0..<3, id: \.self) { what in
                        Text(["read (r)", "write (w)", "run (x)"][what]).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                ForEach(0..<3, id: \.self) { who in
                    GridRow {
                        Text(Permissions.whoNames[who]).font(.callout.weight(.semibold))
                        ForEach(0..<3, id: \.self) { what in
                            Toggle("", isOn: Binding(get: { p.bits[who][what] }, set: { _ in model.toggle(who, what) }))
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .accessibilityLabel("\(Permissions.whoNames[who]) \(["read", "write", "run"][what])")
                        }
                    }
                }
            }
            Toggle("It's a folder (then x means \"may go into it\")", isOn: $model.permissions.isFolder).toggleStyle(.checkbox)
            HStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Octal").font(.caption).foregroundStyle(.secondary)
                    TextField("644", text: $model.octalDraft)
                        .textFieldStyle(.roundedBorder)
                        .font(Theme.code(codeFontSize + 4))
                        .frame(width: 80)
                        .onSubmit { model.applyDraft() }
                }
                reading("Symbolic", p.symbolic)
                reading("ls -l", p.lsString)
            }
            Text(AttributedString.inlineMarkdown("Each octal digit adds up r = 4, w = 2, x = 1, for user, group and others. "
                 + "`chmod \(p.octal) file` sets all three at once; `chmod u+x file` changes just one bit."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func reading(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(Theme.code(codeFontSize + 4)).foregroundStyle(Theme.gold).textSelection(.enabled)
        }
    }
}

// MARK: - Redirection Plumbing

struct RedirectionPlumbingView: View {
    @Bindable var model: RedirectionPlumbingModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        let plumbing = model.plumbing
        VStack(alignment: .leading, spacing: 14) {
            Text(plumbing.line).font(Theme.code(codeFontSize + 1)).foregroundStyle(Theme.codeText)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 8))
                .textSelection(.enabled)
            HStack {
                Menu {
                    ForEach(Plumbing.pieces, id: \.self) { piece in Button(piece) { model.plumbing.redirections.append(piece) } }
                } label: { Label("Add a redirection", systemImage: "plus") }
                .fixedSize()
                Toggle("Pipe into `cat -n`", isOn: $model.plumbing.piped).toggleStyle(.checkbox)
                Spacer()
                Button("Undo") { _ = model.plumbing.redirections.popLast() }.disabled(plumbing.redirections.isEmpty)
                Button("Clear") { model.plumbing.redirections = [] }.disabled(plumbing.redirections.isEmpty)
            }
            Text("Applied left to right. After each one, where do file descriptors 1 (stdout) and 2 (stderr) point?")
                .font(.caption).foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 6) {
                GridRow {
                    Text("Step").font(.caption.weight(.semibold))
                    Text("1 stdout →").font(.caption.weight(.semibold))
                    Text("2 stderr →").font(.caption.weight(.semibold))
                }
                ForEach(Array(plumbing.steps.enumerated()), id: \.offset) { index, step in
                    GridRow {
                        Text(step.label).font(Theme.code(codeFontSize - 1))
                        pill(step.out, last: index == plumbing.steps.count - 1)
                        pill(step.err, last: index == plumbing.steps.count - 1)
                    }
                }
            }
            let final = plumbing.final
            Text("So `out` goes to **\(final.out.label)**, and `err` goes to **\(final.err.label)**.")
                .font(.callout)
            Text(AttributedString.inlineMarkdown("`2>&1` copies wherever stdout points *at that moment*: put it after `> file` to send both there."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func pill(_ target: Plumbing.Target, last: Bool) -> some View {
        Text(target.label)
            .font(.caption.weight(last ? .bold : .regular))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color(target).opacity(last ? 0.35 : 0.15), in: Capsule())
    }

    private func color(_ target: Plumbing.Target) -> Color {
        switch target {
        case .screen: Theme.accent
        case .null: .gray
        case .pipe: Theme.gold
        case .file: Theme.pass
        }
    }
}

// MARK: - Exit Code Junction

struct ExitCodeJunctionView: View {
    @Bindable var model: ExitCodeJunctionModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        let junction = model.junction
        let outcome = junction.outcome
        VStack(alignment: .leading, spacing: 14) {
            Text(junction.line).font(Theme.code(codeFontSize + 1))
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 8))
                .textSelection(.enabled)
            Toggle("set -e (stop the script when a command fails)", isOn: $model.junction.setE).toggleStyle(.checkbox)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(junction.stops.enumerated()), id: \.element.id) { index, stop in
                    HStack(spacing: 10) {
                        Image(systemName: outcome.ran[index] ? "car.side.fill" : "car.side")
                            .foregroundStyle(outcome.ran[index] ? (stop.status == 0) != stop.negated ? Theme.pass : Theme.fail : .secondary)
                            .accessibilityLabel(outcome.ran[index] ? "ran" : "skipped")
                        Toggle("!", isOn: $model.junction.stops[index].negated).toggleStyle(.button)
                            .help("! flips the status: success becomes failure and the other way round")
                        Picker("", selection: $model.junction.stops[index].status) {
                            Text("true (0)").tag(0)
                            Text("false (1)").tag(1)
                            Text("(exit 2)").tag(2)
                        }
                        .labelsHidden()
                        .fixedSize()
                        Text(outcome.ran[index] ? "ran" : "skipped").font(.caption).foregroundStyle(.secondary)
                        if outcome.exitedAt == index { Text("set -e stops here").font(.caption.weight(.bold)).foregroundStyle(Theme.fail) }
                        Spacer()
                        Button { model.remove(at: index) } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless).disabled(junction.stops.count <= 1)
                            .accessibilityLabel("Remove command \(index + 1)")
                    }
                    if index < junction.ops.count {
                        Picker("", selection: $model.junction.ops[index]) {
                            Text("&&  (only if it worked)").tag("&&")
                            Text("||  (only if it failed)").tag("||")
                            Text(";  (whatever happened)").tag(";")
                        }
                        .labelsHidden()
                        .fixedSize()
                        .padding(.leading, 28)
                    }
                }
            }
            Button { model.add(status: 0) } label: { Label("Add a command", systemImage: "plus") }
            Text(outcome.exitedAt != nil ? "set -e ended the script; its exit status is \(outcome.status)."
                 : "Final status, $?: \(outcome.status)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(outcome.status == 0 ? Theme.pass : Theme.fail)
        }
    }
}

// MARK: - Regex Road Signs

struct RegexRoadSignsView: View {
    @Bindable var model: RegexRoadSignsModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                TextField("pattern", text: $model.pattern)
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize + 1))
                    .autocorrectionDisabled()
                    .accessibilityLabel("Pattern")
                Picker("Mode", selection: $model.mode) {
                    ForEach(RegexRoadSignsModel.Mode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            if let error = model.error {
                Label(error, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(Theme.fail)
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(model.lines.enumerated()), id: \.offset) { index, line in
                    let hit = model.matched.contains(index + 1)
                    HStack(spacing: 8) {
                        Image(systemName: hit ? "checkmark.circle.fill" : "circle").foregroundStyle(hit ? Theme.pass : .secondary)
                        Text(highlight(line, pieces: model.pieces[index + 1] ?? []))
                            .font(Theme.code(codeFontSize))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(hit ? "matches" : "no match")
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 8))
            Text("\(model.matched.count) of \(model.lines.count) lines match").font(.headline.monospacedDigit())
            DisclosureGroup("Edit the lines") {
                TextEditor(text: Binding(get: { model.lines.joined(separator: "\n") },
                                         set: { model.lines = $0.components(separatedBy: "\n") }))
                    .font(Theme.code(codeFontSize - 1))
                    .frame(height: 110)
                    .scrollContentBackground(.hidden)
                    .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 6))
            }
            Text(AttributedString.inlineMarkdown(model.mode == .bre
                 ? "Basic regex (plain `grep`): `+`, `?`, `|` and `{n}` are ordinary characters unless written `\\+`, `\\?`, `\\|`, `\\{n\\}`."
                 : model.mode == .ere ? "Extended regex (`grep -E`): `+ ? | {n} ( )` work as operators without backslashes."
                 : "zsh patterns are globs, not regexes, and must match the *whole* line: `*Kanab*`, `<1-31>`, `(Moab|Wall)*`."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    /// Bolds each matched piece, in order.
    private func highlight(_ line: String, pieces: [String]) -> AttributedString {
        var text = AttributedString(line)
        text.foregroundColor = Theme.codeText
        var searchFrom = text.startIndex
        for piece in pieces where !piece.isEmpty {
            guard let range = text[searchFrom...].range(of: piece) else { continue }
            text[range].backgroundColor = Theme.gold.opacity(0.35)
            text[range].foregroundColor = .white
            searchFrom = range.upperBound
        }
        return text
    }
}
