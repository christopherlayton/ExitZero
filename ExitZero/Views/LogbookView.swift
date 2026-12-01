import SwiftUI

/// The Logbook: rank and miles, the house battery and streak, the Postcards recovered so far,
/// badges, and progress on every leg. (Ported from Sample Space's Pilot Profile.)
struct LogbookView: View {
    @Environment(GameModel.self) private var model
    @State private var confirmReset = false

    var body: some View {
        ZStack {
            SkyView(animated: false)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let problem = model.progressProblem {
                        Label(problem, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Theme.warn)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.warn.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    }
                    HStack(alignment: .top, spacing: 18) {
                        RankCard(miles: model.miles, stars: model.progress.totalStars)
                        BatteryCard(solar: model.solar, practiceDays: model.progress.practiceDays, today: model.now())
                    }
                    PostcardsCard(legs: model.legs)
                    BadgesCard(earned: model.progress.badges)
                    LegsCard(legs: model.legs, stars: model.bestStars)
                    HStack {
                        Spacer()
                        Button("Reset All Progress…", role: .destructive) { confirmReset = true }
                            .controlSize(.small)
                    }
                }
                .padding(24)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("Logbook")
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset) {
            Button("Reset Everything", role: .destructive) { model.resetProgress() }
        } message: {
            Text("Stars, miles, rank, badges, streak, Postcards and saved code will all be erased. This can't be undone.")
        }
    }
}

// MARK: - Cards

private struct Card<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .textCase(.uppercase)
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct RankCard: View {
    let miles: Int
    let stars: Int

    var body: some View {
        let rank = Rank.forMiles(miles)
        Card(title: "Rank", symbol: "steeringwheel") {
            HStack(spacing: 14) {
                Image(systemName: rank.symbol)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 56, height: 56)
                    .background(Theme.gold.opacity(0.12), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(rank.title).font(Theme.titleFont)
                    Text("\(miles) miles · \(stars) ★").font(.headline.monospacedDigit()).foregroundStyle(Theme.gold)
                }
            }
            if let next = rank.next {
                ProgressView(value: Rank.progress(miles: miles)).tint(Theme.gold)
                Text("\(next.minimumMiles - miles) miles to \(next.title)")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("The top rank. The road is yours.").font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                ForEach(Rank.allCases, id: \.self) { r in
                    Image(systemName: r.symbol)
                        .font(.caption)
                        .foregroundStyle(r <= rank ? Theme.gold : .white.opacity(0.25))
                        .help("\(r.title): \(r.minimumMiles) miles")
                }
            }
        }
    }
}

private struct BatteryCard: View {
    let solar: SolarCharge
    let practiceDays: [String]
    let today: Date

    var body: some View {
        Card(title: "House battery and streak", symbol: "sun.max.fill") {
            HStack(spacing: 18) {
                Gauge(value: solar.charge) {
                    Text("Charge")
                } currentValueLabel: {
                    Text("\(Int((solar.charge * 100).rounded()))%")
                }
                .gaugeStyle(.accessoryCircular)
                .tint(solar.charge > 0.5 ? Theme.pass : (solar.charge > 0.25 ? Theme.warn : Theme.fail))
                .scaleEffect(1.3)
                .frame(width: 70, height: 70)
                VStack(alignment: .leading, spacing: 4) {
                    Label("\(solar.streak)-day streak", systemImage: "sun.max.fill")
                        .font(.headline)
                        .foregroundStyle(solar.streak > 0 ? .orange : .secondary)
                    Text("Best: \(solar.bestStreak) day\(solar.bestStreak == 1 ? "" : "s")")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(solar.practisedToday ? "Practised today. Battery full."
                         : "Press Check on any level today to charge up.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            DayGrid(practiceDays: Set(practiceDays), today: today)
            Text("Each day away drains 25%. Four days away in a row and the streak restarts. "
                 + "Miles, stars and badges are never lost.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The last four weeks, one square per day, lit on practice days.
private struct DayGrid: View {
    let practiceDays: Set<String>
    let today: Date

    var body: some View {
        let calendar = Calendar.current
        let days = (0..<28).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        VStack(alignment: .leading, spacing: 4) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(14), spacing: 4), count: 14), spacing: 4) {
                ForEach(days, id: \.self) { day in
                    let practised = practiceDays.contains(DayKey.key(for: day))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(practised ? Theme.gold : Color.white.opacity(0.08))
                        .overlay(RoundedRectangle(cornerRadius: 3)
                            .stroke(calendar.isDate(day, inSameDayAs: today) ? Theme.accent : .clear))
                        .frame(width: 14, height: 14)
                        .help("\(day.formatted(date: .abbreviated, time: .omitted))\(practised ? ": practised" : "")")
                }
            }
            Text("Last 4 weeks").font(.caption2).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Practised on \(days.filter { practiceDays.contains(DayKey.key(for: $0)) }.count) of the last 28 days")
    }
}

/// Mags's Postcards recovered so far, one per completed leg (see STORY.md).
private struct PostcardsCard: View {
    let legs: [Leg]

    var body: some View {
        let withCards = legs.filter { $0.postcard != nil }
        let recovered = withCards.filter { $0.status == .completed }
        Card(title: "Postcards \(recovered.count)/\(withCards.count)", symbol: "envelope.open.fill") {
            Text("Each leg you complete recovers one of Mags's Postcards from the glovebox drive.")
                .font(.callout)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(withCards) { leg in
                    if leg.status == .completed, let postcard = leg.postcard {
                        PostcardView(postcard: postcard)
                    } else {
                        Label("Complete \(leg.name) to recover this one", systemImage: "lock.fill")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

private struct BadgesCard: View {
    let earned: [String: Date]

    var body: some View {
        Card(title: "Badges \(earned.count)/\(Badge.all.count)", symbol: "rosette") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], alignment: .leading, spacing: 12) {
                ForEach(Badge.all) { badge in
                    let date = earned[badge.id]
                    HStack(spacing: 10) {
                        BadgeIcon(badge: badge, earned: date != nil)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(badge.title).font(.callout.weight(.semibold))
                                .foregroundStyle(date != nil ? .primary : .secondary)
                            Text(badge.detail).font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let date {
                                Text(date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption2).foregroundStyle(Theme.gold)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(date != nil ? "Earned" : "Not earned yet")
                }
            }
        }
    }
}

private struct LegsCard: View {
    let legs: [Leg]
    let stars: (String) -> Int?

    var body: some View {
        Card(title: "The route", symbol: "map") {
            VStack(spacing: 10) {
                ForEach(legs) { leg in
                    let cleared = leg.levels.filter { stars($0.id) != nil }.count
                    let earned = leg.levels.reduce(0) { $0 + (stars($1.id) ?? 0) }
                    HStack(spacing: 10) {
                        Text("\(leg.id)").font(.caption.monospacedDigit().weight(.bold))
                            .frame(width: 22, height: 22)
                            .background(Theme.accent.opacity(leg.status == .locked ? 0.1 : 0.3), in: Circle())
                        Text(leg.name).frame(width: 170, alignment: .leading)
                            .foregroundStyle(leg.status == .locked ? .secondary : .primary)
                        if leg.levels.isEmpty {
                            Text("No stops yet").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                        } else {
                            ProgressView(value: Double(cleared), total: Double(leg.levels.count))
                                .tint(Theme.accent)
                            Text("\(cleared)/\(leg.levels.count)").monospacedDigit()
                                .frame(width: 44, alignment: .trailing)
                            Label("\(earned)/\(leg.levels.count * 3)", systemImage: "star.fill")
                                .monospacedDigit()
                                .foregroundStyle(Theme.gold)
                                .frame(width: 70, alignment: .trailing)
                        }
                        Image(systemName: leg.status == .completed ? "checkmark.seal.fill"
                              : (leg.status == .locked ? "lock.fill" : "circle.dotted"))
                            .foregroundStyle(leg.status == .completed ? Theme.gold : .secondary)
                            .frame(width: 18)
                    }
                    .font(.callout)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
