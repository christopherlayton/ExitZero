import SwiftUI

/// A Finder Translate level's steps, each drawn as a small Finder window showing what the step
/// did, with the action as a badge. Drawn natively; nothing here touches the real Finder.
struct FinderCardsView: View {
    let scene: FinderScene

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("In Finder", systemImage: "macwindow")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .textCase(.uppercase)
            ForEach(scene.frames) { frame in
                FinderCard(folder: scene.folder, frame: frame)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Finder steps")
    }
}

private struct FinderCard: View {
    let folder: String
    let frame: FinderScene.Frame

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(frame.id + 1)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .frame(width: 20, height: 20)
                    .background(Theme.accent.opacity(0.3), in: Circle())
                Text(AttributedString.inlineMarkdown(frame.step.caption ?? frame.badge))
                    .font(.callout.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text(frame.badge)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Theme.gold.opacity(0.2), in: Capsule())
                    .foregroundStyle(Theme.gold)
            }
            window
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(frame.id + 1): \(frame.step.caption ?? frame.badge). Folder \(folder) now holds "
                            + frame.rows.map(\.name).joined(separator: ", "))
    }

    private var window: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach([Color.red, .yellow, .green], id: \.self) { c in Circle().fill(c.opacity(0.8)).frame(width: 9, height: 9) }
                Spacer()
                Label(folder, systemImage: "folder").font(.caption.weight(.semibold))
                Spacer()
                Color.clear.frame(width: 39, height: 1)
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(Color(white: 0.22))
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Favourites").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(["Desktop", "Documents", "Downloads"], id: \.self) { place in
                        Label(place, systemImage: place == "Downloads" ? "arrow.down.circle" : "folder")
                            .font(.caption2)
                            .foregroundStyle(place == folder ? Theme.accent : .secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(8)
                .frame(width: 100, alignment: .leading)
                .background(Color(white: 0.17))
                VStack(alignment: .leading, spacing: 0) {
                    if frame.rows.isEmpty {
                        Text("Empty folder").font(.caption).foregroundStyle(.secondary).padding(8)
                    }
                    ForEach(Array(frame.rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 6) {
                            Image(systemName: row.isFolder ? "folder.fill" : icon(row.name))
                                .foregroundStyle(row.isFolder ? Theme.accent : .secondary)
                                .frame(width: 14)
                            Text(row.name).lineLimit(1)
                            Spacer()
                            if row.contains > 0 {
                                Text("+\(row.contains)").font(.caption2.weight(.bold)).foregroundStyle(Theme.gold)
                            }
                        }
                        .font(.caption)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(row.selected ? Color.accentColor.opacity(0.75)
                                    : row.highlight ? Theme.gold.opacity(0.18) : .clear)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(white: 0.12))
            }
            .frame(minHeight: 70)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.12)))
    }

    private func icon(_ name: String) -> String {
        switch (name as NSString).pathExtension.lowercased() {
        case "jpg", "jpeg", "heic", "png": "photo"
        case "txt", "md", "csv": "doc.text"
        case "sh", "zsh": "terminal"
        case "pdf": "doc.richtext"
        default: "doc"
        }
    }
}
