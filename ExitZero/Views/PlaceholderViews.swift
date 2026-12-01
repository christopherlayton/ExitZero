import SwiftUI

/// The Campfire (spaced-repetition review). The scheduler is ported (`Models/Review.swift`);
/// the screen arrives in Step 12.
struct CampfireView: View {
    var body: some View {
        ZStack {
            SkyView(animated: false)
            ContentUnavailableView {
                Label("The fire isn't lit yet", systemImage: "flame")
            } description: {
                Text("Quick review cards for the skills you've cleared will gather here: fill in the command, "
                     + "concept questions, and \u{201C}which tool?\u{201D} (grep, sed, awk, cut, sort, find, xargs, tr).")
            }
            .padding(30)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: 560)
        }
        .navigationTitle("Campfire")
    }
}

/// The Garage: interactive tools (Steps 7, 10 and 13).
struct GarageView: View {
    private let tools: [(name: String, symbol: String, detail: String)] = [
        ("Expansion Engine", "gearshape.2", "Watch a command line turn into arguments, one expansion at a time."),
        ("Pipeline Garage", "arrow.right.arrow.left", "Build a pipeline from blocks; see the text between every stage."),
        ("Glob Garden", "leaf", "Type a glob and watch the matching files light up."),
        ("Permissions Panel", "lock.shield", "Toggle rwx bits; octal, symbolic and ls -l update together."),
        ("Redirection Plumbing", "drop", "File descriptors 0, 1 and 2 as pipes you can reroute."),
        ("Exit Code Junction", "arrow.triangle.branch", "Drive an exit status through &&, || and ;."),
        ("Regex Road Signs", "textformat.abc", "Test patterns: BRE, ERE and zsh, with matches highlighted."),
        ("Process Tree", "point.3.connected.trianglepath.dotted", "Subshells, pipes and jobs, and who holds which variable."),
        ("PATH Finder", "signpost.right", "How a command name is found: alias, function, builtin, $PATH."),
        ("Cron Clock", "clock", "A cron line and a launchd schedule side by side, with the next runs."),
    ]

    var body: some View {
        ZStack {
            SkyView(animated: false)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("The Garage")
                        .font(Theme.titleFont)
                    Text("Tools that make the shell's invisible steps visible. None are built yet.")
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12)], spacing: 12) {
                        ForEach(tools, id: \.name) { tool in
                            VStack(alignment: .leading, spacing: 6) {
                                Label(tool.name, systemImage: tool.symbol)
                                    .font(.headline)
                                Text(tool.detail)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                            .opacity(0.8)
                            .accessibilityElement(children: .combine)
                            .accessibilityHint("Not built yet")
                        }
                    }
                }
                .padding(28)
                .frame(maxWidth: 900)
            }
        }
        .navigationTitle("Garage")
    }
}
