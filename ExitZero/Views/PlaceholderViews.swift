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

/// The Logbook: rank, miles, battery and streak, badges and Postcards. The full profile
/// (progress per leg, reset) comes with Step 5.
struct LogbookView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        let player = model.player
        let solar = model.solar
        ZStack {
            SkyView(animated: false)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 14) {
                        Image(systemName: player.rank.symbol)
                            .font(.system(size: 34))
                            .foregroundStyle(Theme.accent)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.rank.title).font(Theme.titleFont)
                            ProgressView(value: Rank.progress(miles: player.miles))
                                .frame(width: 260)
                            Text(player.rank.next.map { "\(player.miles) of \($0.minimumMiles) miles to \($0.title)" }
                                 ?? "\(player.miles) miles: the top rank")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 12) {
                        stat("Stars", "\(player.stars)", "star.fill")
                        stat("Battery", "\(Int((player.charge * 100).rounded()))%", "battery.100percent")
                        stat("Streak", "\(solar.streak) days", "sun.max.fill")
                        stat("Best streak", "\(solar.bestStreak) days", "trophy.fill")
                    }

                    if let problem = model.progressProblem {
                        Label(problem, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Theme.warn)
                    }

                    Text("Badges").font(.title3.weight(.bold))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                        ForEach(Badge.all) { badge in
                            let earned = model.progress.badges[badge.id] != nil
                            HStack(spacing: 10) {
                                BadgeIcon(badge: badge, earned: earned, size: 36)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(badge.title).font(.callout.weight(.semibold))
                                    Text(badge.detail).font(.caption).foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(earned ? "Earned" : "Not earned yet")
                        }
                    }

                    Text("Postcards").font(.title3.weight(.bold))
                    let postcards = model.legs.filter { $0.status == .completed }.compactMap(\.postcard)
                    if postcards.isEmpty {
                        Text("Complete a leg to recover one of Mags's Postcards from the glovebox drive.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(postcards, id: \.title) { PostcardView(postcard: $0) }
                    }
                }
                .padding(28)
                .frame(maxWidth: 900, alignment: .leading)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                .padding(24)
            }
        }
        .navigationTitle("Logbook")
    }

    private func stat(_ title: String, _ value: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.title3, design: .rounded).weight(.bold))
        }
        .padding(12)
        .frame(minWidth: 120, alignment: .leading)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}
