import SwiftUI

// Views for Step 13's Garage tools (models in Garage/GarageTools3.swift).

// MARK: - Process Tree

struct ProcessTreeView: View {
    @Bindable var model: ProcessTreeModel
    @Environment(\.codeFontSize) private var codeFontSize
    @State private var name = "trip"
    @State private var value = "Maine"

    var body: some View {
        let tree = model.tree
        let outcome = tree.outcome
        let depths = tree.depths
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Picker("Shell", selection: $model.tree.shell) {
                    Text("Bash").tag(ShellKind.bash)
                    Text("zsh").tag(ShellKind.zsh)
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .onChange(of: model.tree.shell) { model.changed() }
                Spacer()
                Text("Each box is a process. A copy of the variables goes down; nothing comes back up.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            GroupBox("The script") {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(tree.steps.enumerated()), id: \.element.id) { index, step in
                        HStack(spacing: 6) {
                            Text(label(step.op, shell: tree.shell))
                                .font(Theme.code(codeFontSize))
                                .padding(.leading, CGFloat(depths[index]) * 22)
                            Spacer()
                            Button { model.move(from: index, by: -1) } label: { Image(systemName: "chevron.up") }
                                .disabled(index == 0).accessibilityLabel("Move up")
                            Button { model.move(from: index, by: 1) } label: { Image(systemName: "chevron.down") }
                                .disabled(index == tree.steps.count - 1).accessibilityLabel("Move down")
                            Button { model.remove(at: index) } label: { Image(systemName: "trash") }
                                .accessibilityLabel("Remove")
                        }
                        .buttonStyle(.borderless)
                    }
                    if tree.steps.isEmpty { Text("Empty. Add a line below.").foregroundStyle(.secondary) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            HStack(spacing: 8) {
                TextField("name", text: $name).frame(width: 90)
                Text("=")
                TextField("value", text: $value).frame(width: 90)
                let okName = ProcessTree.isName(name), okValue = ProcessTree.isValue(value)
                Button("Set") { model.add(.set(name, value)) }.disabled(!okName || !okValue)
                Button("Export") { model.add(.export(name)) }.disabled(!okName)
                Button("Echo") { model.add(.show(name)) }.disabled(!okName)
                Menu("Open") {
                    ForEach(ProcessTree.Kind.allCases) { kind in Button(kind.title) { model.add(.open(kind)) } }
                }
                .fixedSize()
                Button("Close") { model.add(.close) }
            }
            .textFieldStyle(.roundedBorder)
            .font(Theme.code(codeFontSize))
            .autocorrectionDisabled()

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Processes").font(.headline)
                    ForEach(outcome.nodes) { node in
                        nodeBox(node, shell: tree.shell)
                            .padding(.leading, CGFloat(node.depth) * 22)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Printed").font(.headline)
                    ForEach(Array(outcome.printed.enumerated()), id: \.offset) { _, line in
                        Text(line.text).font(Theme.code(codeFontSize))
                            .padding(.leading, CGFloat(line.depth) * 12)
                    }
                    Button {
                        Task { await model.askShell() }
                    } label: {
                        Label("Ask \(tree.shell == .zsh ? "zsh" : "Bash")", systemImage: "terminal")
                    }
                    .disabled(model.running)
                    if let real = model.realOutput {
                        let agrees = real == outcome.printed.map(\.text)
                        Label(agrees ? "The real shell printed the same lines." : "The real shell printed:\n" + real.joined(separator: "\n"),
                              systemImage: agrees ? "checkmark.circle" : "exclamationmark.triangle")
                            .font(.callout)
                            .foregroundStyle(agrees ? Theme.pass : Theme.warn)
                    }
                }
                .frame(width: 260, alignment: .leading)
            }

            DisclosureGroup("The script as the shell sees it") {
                CodeBlock(code: tree.displayScript)
            }
        }
    }

    private func label(_ op: ProcessTree.Op, shell: ShellKind) -> String {
        switch op {
        case .set(let n, let v): "\(n)=\(v)"
        case .export(let n): "export \(n)"
        case .show(let n): "echo \"$\(n)\""
        case .open(.subshell): "( subshell"
        case .open(.child): "\(shell == .zsh ? "zsh" : "bash")   (a new shell program)"
        case .open(.pipe): "true | {"
        case .open(.background): "{   (in the background, &)"
        case .close: "close"
        }
    }

    private func nodeBox(_ node: ProcessTree.Node, shell: ShellKind) -> some View {
        let title: String = switch node.kind {
        case nil: "main shell"
        case .subshell?: "subshell ( )"
        case .child?: "child \(shell == .zsh ? "zsh" : "bash")"
        case .pipe?: node.separate ? "pipe: subshell" : "pipe: zsh runs it in the same shell"
        case .background?: "background job &"
        }
        let vars = node.vars.sorted { $0.key < $1.key }
            .map { node.exported.contains($0.key) ? "\($0.key)=\($0.value) (exported)" : "\($0.key)=\($0.value)" }
        return VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: node.separate ? "square.stack.3d.up" : "arrow.turn.down.right").font(.callout.weight(.semibold))
            Text(vars.isEmpty ? "no variables" : vars.joined(separator: "\n"))
                .font(Theme.code(codeFontSize - 1)).foregroundStyle(.secondary)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(node.separate ? 0.07 : 0.03), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - PATH Finder

struct PathFinderView: View {
    @Bindable var model: PathFinderModel
    @Environment(\.codeFontSize) private var codeFontSize
    @State private var newAlias = ""
    @State private var newAliasValue = ""
    @State private var newFunction = ""
    @State private var newFolder = ""

    var body: some View {
        let finder = model.finder
        let candidates = finder.candidates
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("type -a").font(Theme.code(codeFontSize + 1))
                TextField("command name", text: $model.finder.name)
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize + 1))
                    .autocorrectionDisabled()
                    .frame(width: 180)
                    .accessibilityLabel("Command name")
                Spacer()
                Button { Task { await model.askBash() } } label: { Label("Ask Bash", systemImage: "terminal") }
                    .disabled(model.running || !PathFinder.isWord(finder.name))
            }

            VStack(alignment: .leading, spacing: 4) {
                if candidates.isEmpty {
                    Text("bash: \(finder.name): command not found").font(Theme.code(codeFontSize)).foregroundStyle(Theme.fail)
                }
                ForEach(Array(candidates.enumerated()), id: \.offset) { index, candidate in
                    HStack {
                        Image(systemName: index == 0 ? "play.fill" : "circle.dashed")
                            .foregroundStyle(index == 0 ? Theme.pass : .secondary)
                        Text("\(finder.name) is \(candidate.text)").font(Theme.code(codeFontSize))
                        if index == 0 { Text("runs").font(.caption.weight(.bold)).foregroundStyle(Theme.pass) }
                        else { Text("hidden behind the first").font(.caption).foregroundStyle(.secondary) }
                    }
                }
                if let real = model.realCandidates {
                    let agrees = real == candidates
                    Label(agrees ? "Bash's own type -a says the same." : "Bash says: " + real.map(\.text).joined(separator: ", "),
                          systemImage: agrees ? "checkmark.circle" : "exclamationmark.triangle")
                        .font(.callout).foregroundStyle(agrees ? Theme.pass : Theme.warn)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 8))

            Text("Bash tries, in order: aliases, keywords, functions, builtins, then each $PATH folder from left to right.")
                .font(.caption).foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 16) {
                GroupBox("Aliases") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(finder.aliases.sorted(by: { $0.key < $1.key }), id: \.key) { alias, value in
                            HStack {
                                Text("alias \(alias)='\(value)'").font(Theme.code(codeFontSize - 1))
                                Spacer()
                                Button { model.finder.aliases[alias] = nil } label: { Image(systemName: "trash") }
                                    .buttonStyle(.borderless).accessibilityLabel("Remove alias \(alias)")
                            }
                        }
                        HStack {
                            TextField("name", text: $newAlias).frame(width: 70)
                            TextField("ls -l", text: $newAliasValue)
                            Button("Add") {
                                model.finder.aliases[newAlias] = newAliasValue
                                newAlias = ""; newAliasValue = ""
                            }
                            .disabled(!PathFinder.isWord(newAlias) || !PathFinder.isAliasValue(newAliasValue))
                        }
                    }
                    .padding(4)
                }
                GroupBox("Functions") {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(finder.functions, id: \.self) { function in
                            HStack {
                                Text("\(function)() { … }").font(Theme.code(codeFontSize - 1))
                                Spacer()
                                Button { model.finder.functions.removeAll { $0 == function } } label: { Image(systemName: "trash") }
                                    .buttonStyle(.borderless).accessibilityLabel("Remove function \(function)")
                            }
                        }
                        HStack {
                            TextField("name", text: $newFunction)
                            Button("Add") {
                                model.finder.functions.append(newFunction)
                                newFunction = ""
                            }
                            .disabled(!PathFinder.isWord(newFunction) || finder.functions.contains(newFunction))
                        }
                    }
                    .padding(4)
                }
            }
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()

            GroupBox("PATH=\(finder.pathValue)") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(finder.folders.enumerated()), id: \.element.id) { index, folder in
                        HStack {
                            Text("\(index + 1).").monospacedDigit().foregroundStyle(.secondary)
                            Text(folder.path).font(Theme.code(codeFontSize - 1)).frame(width: 150, alignment: .leading)
                            TextField("commands, comma-separated", text: Binding(
                                get: { folder.commands.joined(separator: ", ") },
                                set: { text in
                                    model.finder.folders[index].commands = text.split(separator: ",")
                                        .map { $0.trimmingCharacters(in: .whitespaces) }.filter(PathFinder.isWord)
                                }))
                                .font(Theme.code(codeFontSize - 1))
                            Button { model.moveFolder(from: index, by: -1) } label: { Image(systemName: "chevron.up") }
                                .disabled(index == 0).accessibilityLabel("Move \(folder.path) earlier")
                            Button { model.moveFolder(from: index, by: 1) } label: { Image(systemName: "chevron.down") }
                                .disabled(index == finder.folders.count - 1).accessibilityLabel("Move \(folder.path) later")
                            Button { model.finder.folders.remove(at: index) } label: { Image(systemName: "trash") }
                                .accessibilityLabel("Remove \(folder.path)")
                        }
                        .buttonStyle(.borderless)
                    }
                    HStack {
                        TextField("/usr/local/bin", text: $newFolder).font(Theme.code(codeFontSize - 1))
                        Button("Add folder") {
                            model.finder.folders.append(.init(path: newFolder, commands: []))
                            newFolder = ""
                        }
                        .disabled(!PathFinder.isFolder(newFolder))
                    }
                }
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .padding(4)
            }
        }
    }
}

// MARK: - Cron Clock

struct CronClockView: View {
    @Bindable var model: CronClockModel
    @Environment(\.codeFontSize) private var codeFontSize

    private let examples = ["30 7 * * *", "*/15 * * * *", "0 9 * * 1-5", "0 0 1 * *", "0 18 * * sat,sun", "@hourly"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                TextField("minute hour day month weekday", text: $model.line)
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize + 2))
                    .autocorrectionDisabled()
                    .accessibilityLabel("Cron schedule")
                Text("command").font(Theme.code(codeFontSize + 2)).foregroundStyle(.secondary)
            }
            HStack(spacing: 0) {
                ForEach(["minute", "hour", "day of month", "month", "weekday"], id: \.self) { label in
                    Text(label).font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            HStack {
                Text("Try:").font(.caption).foregroundStyle(.secondary)
                ForEach(examples, id: \.self) { example in
                    Button(example) { model.line = example }.font(Theme.code(codeFontSize - 2)).buttonStyle(.bordered)
                }
            }
            switch model.parsed {
            case .failure(let error):
                Label(error.message, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.warn)
            case .success(let schedule):
                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("The next ten runs").font(.headline)
                        ForEach(model.nextRuns, id: \.self) { date in
                            Text(date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year().hour().minute()))
                                .font(Theme.code(codeFontSize)).monospacedDigit()
                        }
                        if model.nextRuns.isEmpty { Text("Never (no such date).").foregroundStyle(Theme.warn) }
                    }
                    .frame(width: 260, alignment: .leading)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("The same in a launchd plist").font(.headline)
                        if let plist = schedule.launchdPlist {
                            CodeBlock(code: plist)
                        } else {
                            Text("That needs \(schedule.launchdEntryCount) dictionaries, one for each combination: launchd has no ranges or steps. "
                                 + "Use StartInterval (seconds) for \"every N minutes\" instead.")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                        if schedule.dayOrWeekday {
                            Text("Day of month and weekday are both set, so cron runs on **either**. launchd's manual only says its "
                                 + "rules are \"similar to crontab(5)\", so check this one before relying on it.")
                                .font(.caption).foregroundStyle(Theme.warn)
                        }
                        Text("Unlike cron, launchd runs a missed job when the Mac wakes up.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
