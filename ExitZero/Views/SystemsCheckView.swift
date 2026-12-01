import SwiftUI

/// The systems check's results: a row per tool, with what to do about anything missing.
struct SystemsCheckView: View {
    let check: SystemsCheck

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(check.items) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    icon(item.state)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(.callout.weight(.semibold))
                        switch item.state {
                        case .checking:
                            Text("Checking…").font(.caption).foregroundStyle(.secondary)
                        case .ok(let detail):
                            Text(detail).font(.caption).foregroundStyle(.secondary)
                        case .problem(let detail):
                            Text(detail).font(.caption).foregroundStyle(Theme.warn)
                            Text(item.fix).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
            HStack {
                Button { Task { await check.run() } } label: { Label("Check Again", systemImage: "arrow.clockwise") }
                    .disabled(check.running)
                if check.running { ProgressView().controlSize(.small) }
            }
        }
    }

    @ViewBuilder private func icon(_ state: SystemsCheck.Item.State) -> some View {
        switch state {
        case .checking:
            Image(systemName: "circle.dotted").foregroundStyle(.secondary).accessibilityLabel("checking")
        case .ok:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.pass).accessibilityLabel("ready")
        case .problem:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.warn).accessibilityLabel("problem")
        }
    }
}
