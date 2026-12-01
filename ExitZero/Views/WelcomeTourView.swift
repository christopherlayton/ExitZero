import SwiftUI

/// The welcome tour: shown on first launch (and from Help ▸ Welcome Tour). Four short pages:
/// the story, how a stop works, how your code is kept safe, and a systems check.
struct WelcomeTourView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferences.hasSeenOnboarding) private var hasSeenOnboarding = false
    @State private var page: Int
    @State private var check: SystemsCheck?

    init(startPage: Int = 0) { _page = State(initialValue: startPage) }

    private let pageCount = 4

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                SkyView(animated: false)
                ScrollView {
                    content
                        .padding(32)
                        .frame(maxWidth: 560, alignment: .leading)
                        .frame(maxWidth: .infinity)
                }
            }
            Divider()
            HStack {
                ForEach(0..<pageCount, id: \.self) { i in
                    Circle().fill(i == page ? Theme.accent : Color.white.opacity(0.25)).frame(width: 7, height: 7)
                }
                .accessibilityHidden(true)
                Text("Page \(page + 1) of \(pageCount)").font(.caption).foregroundStyle(.secondary).padding(.leading, 6)
                Spacer()
                if page > 0 { Button("Back") { page -= 1 } }
                if page < pageCount - 1 {
                    Button("Next") { page += 1 }.keyboardShortcut(.defaultAction)
                } else {
                    Button("Start Driving") {
                        hasSeenOnboarding = true
                        dismiss()
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(14)
            .background(Theme.nightBottom)
        }
        .frame(width: 640, height: 520)
        .onAppear {
            if check == nil {
                let c = SystemsCheck(engine: model.engine, engineError: model.engineError)
                check = c
                Task { await c.run() }
            }
        }
    }

    @ViewBuilder private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch page {
            case 0:
                Label("Welcome to Exit Zero", systemImage: "car.side").font(Theme.titleFont)
                Text("You've just bought the *Shebang*, a tired 1990s camper van, from Mags Lund. She left you the keys, the van's old laptop, and the glovebox drive: twenty years of road trips in folders, photos named every which way, and fuel receipts in three date formats.")
                Text("Her note, taped to the steering wheel:")
                Text("“Everything you need to find my favourite places is on the drive. The laptop only speaks shell. Start in the driveway. — M.”")
                    .italic()
                    .padding(12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                Text("Each leg of the road teaches a piece of Bash and zsh, and recovers one of her postcards.")
            case 1:
                Label("How a stop works", systemImage: "map").font(Theme.titleFont)
                bullet("play.fill", "**Run** your script as often as you like. Running is free.")
                bullet("checkmark.seal", "**Check** runs it again and tests it. Clear the stop within par to keep all three stars.")
                bullet("lightbulb", "**Hints** are there when you're stuck; finishing without one earns a star.")
                bullet("flame", "The **Campfire** brings back quick cards on what you've learned, spaced out so it sticks.")
                bullet("wrench.and.screwdriver", "The **Garage** has tools that show the shell's hidden steps. The **Scratch Camp** is a free shell on a copy of your own files.")
            case 2:
                Label("Your code is sandboxed", systemImage: "lock.shield").font(Theme.titleFont)
                Text("Everything you write runs inside macOS's sandbox, in a throwaway folder with a pretend home folder:")
                bullet("network.slash", "No network.")
                bullet("folder.badge.minus", "It can't read or change your own files.")
                bullet("speaker.slash", "Commands that would reach outside, like `open`, `say` or `sudo`, are stand-ins that only record what you asked.")
                Text("If the sandbox isn't working, Exit Zero won't run any code at all. It never falls back to running it unprotected.")
                    .foregroundStyle(.secondary)
            default:
                Label("Systems check", systemImage: "stethoscope").font(Theme.titleFont)
                Text("Exit Zero uses this Mac's own shells and tools. Here's what it found:")
                if let check { SystemsCheckView(check: check) }
                if let check, !check.running, !check.allOK {
                    Text("You can start anyway; levels that need a missing tool will say so. Settings (⌘,) can point Exit Zero at shells installed somewhere else.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .font(.body)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func bullet(_ symbol: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text) } icon: { Image(systemName: symbol).foregroundStyle(Theme.accent) }
    }
}
