import SwiftUI

/// The Expansion Engine: a command line, the pretend folder and variables it sees, and Bash's
/// expansion stages one after another, ending in the argument list the command receives.
struct ExpansionEngineView: View {
    @Bindable var model: ExpansionEngineModel
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        let result = model.result
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Command line").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                TextField("echo photo{1..3}.jpg", text: $model.line)
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize + 1))
                    .autocorrectionDisabled()
                    .accessibilityLabel("Command line")
            }
            HStack(alignment: .top, spacing: 16) {
                variablesEditor
                filesEditor
            }
            if let why = result.unsupported {
                Label(why, systemImage: "exclamationmark.bubble")
                    .foregroundStyle(Theme.warn)
                    .font(.callout)
            }
            ForEach(result.stages) { stage in
                StageRow(stage: stage, isFinal: stage.id == result.stages.count - 1)
            }
            bashCheck(result)
            Text(AttributedString.inlineMarkdown("zsh note: zsh does these stages a little differently. It doesn't word-split an unquoted "
                 + "`$name`, and a wildcard that matches nothing is an error instead of being left as typed."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var variablesEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Variables").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(model.variables.indices, id: \.self) { index in
                HStack(spacing: 4) {
                    TextField("name", text: Binding(get: { model.variables[index].name },
                                                    set: { model.variables[index].name = $0 }))
                        .frame(width: 80)
                    Text("=")
                    TextField("value", text: Binding(get: { model.variables[index].value },
                                                     set: { model.variables[index].value = $0 }))
                    Button { model.variables.remove(at: index) } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Remove variable")
                }
                .textFieldStyle(.roundedBorder)
                .font(Theme.code(codeFontSize - 1))
            }
            Button { model.variables.append(("name", "value")) } label: { Label("Variable", systemImage: "plus") }
                .buttonStyle(.borderless)
                .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var filesEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Files in this folder (folders end in /)").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            TextEditor(text: Binding(get: { model.files.joined(separator: "\n") },
                                     set: { model.files = $0.components(separatedBy: "\n") }))
                .font(Theme.code(codeFontSize - 1))
                .frame(height: 96)
                .scrollContentBackground(.hidden)
                .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 6))
                .accessibilityLabel("Files in the folder, one per line")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bashCheck(_ result: Expansion.Result) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Button {
                Task { await model.askBash() }
            } label: {
                Label("Ask Bash", systemImage: "terminal")
            }
            .disabled(model.askingBash)
            .help("Run the same line in real Bash (in the sandbox) and compare")
            if model.askingBash {
                ProgressView().controlSize(.small)
            } else if let args = model.bashArgs {
                if result.unsupported != nil || args == result.argv {
                    Label("Bash gives: \(args.map { "[\($0)]" }.joined(separator: " "))", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Theme.pass)
                } else {
                    Label("Bash gives \(args.map { "[\($0)]" }.joined(separator: " ")), which differs. Bash is right; the engine is simplified.",
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.warn)
                }
            } else if let error = model.bashError {
                Text(error).foregroundStyle(Theme.fail)
            }
        }
        .font(.callout)
        .textSelection(.enabled)
    }
}

private struct StageRow: View {
    let stage: Expansion.Stage
    let isFinal: Bool
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(stage.title).font(.callout.weight(.semibold))
                    .foregroundStyle(stage.changed || isFinal ? Theme.accent : .secondary)
                if !stage.changed, stage.id > 0, !isFinal {
                    Text("no change").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(stage.words.count) word\(stage.words.count == 1 ? "" : "s")")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            WrapRow(words: stage.words, final: isFinal)
            if stage.changed || stage.id == 0 {
                Text(AttributedString.inlineMarkdown(stage.detail))
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(.white.opacity(stage.changed || isFinal ? 0.06 : 0.02), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}

/// Words as chips, wrapping onto new lines. In the final stage they're numbered like argv.
private struct WrapRow: View {
    let words: [String]
    let final: Bool
    @Environment(\.codeFontSize) private var codeFontSize

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                HStack(spacing: 4) {
                    if final {
                        Text(index == 0 ? "cmd" : "$\(index)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Text(word.isEmpty ? "(empty)" : word.replacingOccurrences(of: "\n", with: "⏎"))
                        .font(Theme.code(codeFontSize))
                        .foregroundStyle(word.isEmpty ? .secondary : Theme.codeText)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(final ? Theme.gold.opacity(0.6) : .white.opacity(0.1)))
            }
        }
    }
}

/// Lays views out left to right, wrapping to a new row when the width runs out.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 600
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
