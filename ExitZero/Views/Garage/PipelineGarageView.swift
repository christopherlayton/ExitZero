import SwiftUI

/// The Pipeline Garage: a pipeline as a column of stages, each with the text it printed, run
/// for real in the sandbox on a copy of the glovebox drive.
struct PipelineGarageView: View {
    @Bindable var model: PipelineGarageModel
    @Environment(\.codeFontSize) private var codeFontSize
    private let suggestions = ["cat receipts/fuel-2019.csv", "tail -n +2", "head -n 5", "cut -d, -f2", "sort", "sort -rn",
                               "uniq", "uniq -c", "wc -l", "grep UT", "tr a-z A-Z"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Each stage reads what the stage above printed. Press **Run** to send text through.")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button { Task { await model.run() } } label: { Label("Run", systemImage: "play.fill") }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(model.running)
            }
            ForEach(model.stages.indices, id: \.self) { index in
                stage(index)
                if index < model.stages.count - 1 {
                    Image(systemName: "arrow.down").foregroundStyle(Theme.gold).frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
            Menu {
                ForEach(suggestions, id: \.self) { s in Button(s) { model.stages.append(s) } }
                Divider()
                Button("Empty stage") { model.stages.append("") }
            } label: { Label("Add a stage", systemImage: "plus") }
            .fixedSize()
            if let error = model.runError {
                Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.fail)
            }
            Text("As one line: `\(model.stages.filter { !$0.isEmpty }.joined(separator: " | "))`")
                .font(Theme.code(codeFontSize - 1))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }

    private func stage(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(index + 1)").font(.caption.monospacedDigit().weight(.bold))
                    .frame(width: 20, height: 20).background(Theme.accent.opacity(0.3), in: Circle())
                TextField("command", text: Binding(get: { model.stages.indices.contains(index) ? model.stages[index] : "" },
                                                   set: { if model.stages.indices.contains(index) { model.stages[index] = $0 } }))
                    .textFieldStyle(.roundedBorder)
                    .font(Theme.code(codeFontSize))
                    .autocorrectionDisabled()
                    .onSubmit { Task { await model.run() } }
                Button { model.stages.remove(at: index) } label: { Image(systemName: "trash") }
                    .buttonStyle(.borderless)
                    .disabled(model.stages.count <= 1)
                    .accessibilityLabel("Remove stage \(index + 1)")
                    .accessibilityLabel("Remove stage \(index + 1)")
            }
            if !model.isStale, model.outputs.indices.contains(index) {
                let output = model.outputs[index]
                VStack(alignment: .leading, spacing: 2) {
                    Text(preview(output.stdout))
                        .font(Theme.code(codeFontSize - 1))
                        .foregroundStyle(Theme.codeText)
                    if !output.stderr.isEmpty {
                        Text(output.stderr).font(Theme.code(codeFontSize - 1)).foregroundStyle(Theme.fail)
                    }
                    Text("\(output.lines) line\(output.lines == 1 ? "" : "s")")
                        .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: 160, alignment: .topLeading)
                .background(Theme.editorBackground, in: RoundedRectangle(cornerRadius: 8))
                .textSelection(.enabled)
            }
        }
    }

    /// The first dozen lines, then how many more.
    private func preview(_ text: String) -> String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        let body = (text.hasSuffix("\n") ? lines.dropLast() : lines[...])
        if body.isEmpty { return "(nothing)" }
        let shown = body.prefix(12).joined(separator: "\n")
        return body.count > 12 ? shown + "\n… \(body.count - 12) more" : shown
    }
}
