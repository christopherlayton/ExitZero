import SwiftUI

/// The main screen: the road trip as a hand-drawn atlas. Each leg is a stop on a winding road;
/// the van is parked at the leg you're on. Choose a stop to see its panel.
struct RoadAtlasView: View {
    @Environment(GameModel.self) private var model
    @State private var selectedID: Leg.ID?
    private var legs: [Leg] { model.legs }
    /// The atlas stays alive under a pushed level, so the sky only moves while it's on screen.
    private var onScreen: Bool { model.path.isEmpty }
    private let mapSize = CGSize(width: 1600, height: 820)

    var body: some View {
        ZStack {
            SkyView(animated: onScreen)

            ScrollView([.horizontal, .vertical]) {
                ZStack {
                    RoadView(legs: legs, mapSize: mapSize)
                    ForEach(legs) { leg in
                        Button {
                            withAnimation(.spring(duration: 0.35)) { selectedID = leg.id }
                        } label: {
                            StopNode(leg: leg, isSelected: leg.id == selectedID)
                        }
                        .buttonStyle(.plain)
                        .position(point(leg))
                    }
                    if let id = model.currentLegID, let leg = legs.first(where: { $0.id == id }) {
                        VanIcon()
                            .frame(width: 54, height: 34)
                            .position(x: point(leg).x, y: point(leg).y - 58)
                            .allowsHitTesting(false)
                            .accessibilityLabel("Your van is parked at \(leg.name)")
                    }
                }
                .frame(width: mapSize.width, height: mapSize.height)
                .padding(.top, 60)
            }
            .scrollIndicators(.hidden)
        }
        .overlay(alignment: .top) { HUDBar(player: model.player).padding(.top, 12) }
        .overlay {
            if let loadError = model.loadError {
                ContentUnavailableView("Couldn't load the road atlas", systemImage: "exclamationmark.triangle",
                                       description: Text(loadError))
                    .padding(30)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .frame(maxWidth: 520)
            }
        }
        .overlay(alignment: .trailing) {
            if let leg = legs.first(where: { $0.id == selectedID }) {
                LegPanel(leg: leg, stars: model.bestStars, isOpen: model.isOpen, open: model.open) {
                    withAnimation(.spring(duration: 0.3)) { selectedID = nil }
                }
                .padding(20)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .navigationTitle("Road Atlas")
    }

    private func point(_ leg: Leg) -> CGPoint {
        CGPoint(x: leg.mapPosition.x * mapSize.width, y: leg.mapPosition.y * mapSize.height)
    }
}

// MARK: - Road

/// The road: tarmac with a dashed centre line, drawn as a smooth curve through the main legs.
/// Open stretches are solid; stretches to locked legs are faded. The optional leg hangs off
/// the end on a dirt spur.
struct RoadView: View {
    let legs: [Leg]
    let mapSize: CGSize

    var body: some View {
        Canvas { ctx, _ in
            let main = legs.filter { !$0.isOptional }
            let points = main.map(point)
            let segments = Self.segments(through: points)
            for (i, segment) in segments.enumerated() {
                let open = main[i + 1].status != .locked
                ctx.opacity = open ? 1 : 0.45
                ctx.stroke(segment, with: .color(Theme.roadEdge), style: StrokeStyle(lineWidth: 26, lineCap: .round))
                ctx.stroke(segment, with: .color(Theme.tarmac), style: StrokeStyle(lineWidth: 20, lineCap: .round))
                ctx.stroke(segment, with: .color(Theme.centreLine.opacity(open ? 0.9 : 0.5)),
                           style: StrokeStyle(lineWidth: 2.5, lineCap: .butt, dash: [12, 10]))
            }
            ctx.opacity = 1
            // Spurs to optional legs, from the last main leg.
            if let last = points.last {
                for leg in legs where leg.isOptional {
                    var spur = Path()
                    spur.move(to: last)
                    let end = point(leg)
                    spur.addQuadCurve(to: end, control: CGPoint(x: last.x + 60, y: (last.y + end.y) / 2))
                    ctx.stroke(spur, with: .color(Theme.sand.opacity(leg.status == .locked ? 0.35 : 0.7)),
                               style: StrokeStyle(lineWidth: 8, lineCap: .round, dash: [3, 9]))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func point(_ leg: Leg) -> CGPoint {
        CGPoint(x: leg.mapPosition.x * mapSize.width, y: leg.mapPosition.y * mapSize.height)
    }

    /// One smooth cubic per pair of neighbouring points (a Catmull-Rom spline), so the road
    /// bends through every stop without corners.
    static func segments(through points: [CGPoint]) -> [Path] {
        guard points.count > 1 else { return [] }
        return (0..<(points.count - 1)).map { i in
            let p0 = points[max(i - 1, 0)], p1 = points[i], p2 = points[i + 1]
            let p3 = points[min(i + 2, points.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            var path = Path()
            path.move(to: p1)
            path.addCurve(to: p2, control1: c1, control2: c2)
            return path
        }
    }
}

// MARK: - Stop

/// A stop on the road: a round road sign with the leg number, and the leg's name below.
private struct StopNode: View {
    let leg: Leg
    let isSelected: Bool
    @State private var hovering = false

    private var locked: Bool { leg.status == .locked }
    private var tint: Color { leg.isOptional ? Theme.sand : (locked ? .gray : Theme.accent) }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(locked ? Color(white: 0.25) : Color(white: 0.08))
                    .frame(width: 44, height: 44)
                Circle()
                    .stroke(isSelected ? Theme.gold : tint, lineWidth: isSelected ? 4 : 3)
                    .frame(width: 44, height: 44)
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                } else {
                    Text("\(leg.id)")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                if leg.status == .completed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.gold)
                        .offset(x: 17, y: -17)
                }
            }
            .shadow(color: .black.opacity(0.5), radius: 4, y: 2)

            VStack(spacing: 1) {
                Text(leg.name)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                Text(leg.label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(.black.opacity(isSelected ? 0.65 : 0.45), in: Capsule())
            .overlay(Capsule().stroke(isSelected ? Theme.gold : .clear, lineWidth: 1.5))
        }
        .opacity(locked ? 0.75 : 1)
        .scaleEffect(hovering ? 1.08 : 1)
        .animation(.spring(duration: 0.25), value: hovering)
        .onHover { hovering = $0 }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(leg.name), \(leg.label), \(locked ? "locked" : (leg.status == .completed ? "complete" : "open"))")
    }
}

// MARK: - Van

/// The *Shebang*: a small side-on camper van, drawn in code.
struct VanIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            // Body, with a sloped nose on the right.
            var body = Path()
            body.move(to: CGPoint(x: w * 0.04, y: h * 0.78))
            body.addLine(to: CGPoint(x: w * 0.04, y: h * 0.16))
            body.addQuadCurve(to: CGPoint(x: w * 0.12, y: h * 0.06), control: CGPoint(x: w * 0.04, y: h * 0.06))
            body.addLine(to: CGPoint(x: w * 0.72, y: h * 0.06))
            body.addLine(to: CGPoint(x: w * 0.92, y: h * 0.42))
            body.addLine(to: CGPoint(x: w * 0.97, y: h * 0.50))
            body.addLine(to: CGPoint(x: w * 0.97, y: h * 0.78))
            body.closeSubpath()
            ctx.fill(body, with: .color(Theme.accent))
            // Cream lower half, like an old camper (a clipped copy, so ctx itself stays unclipped).
            var lower = ctx
            lower.clip(to: body)
            lower.fill(Path(CGRect(x: 0, y: h * 0.50, width: w, height: h)), with: .color(Color(white: 0.94)))
            // Windows.
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.12, y: h * 0.16, width: w * 0.20, height: h * 0.24),
                          cornerRadius: 2), with: .color(Color(white: 0.15)))
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.38, y: h * 0.16, width: w * 0.20, height: h * 0.24),
                          cornerRadius: 2), with: .color(Color(white: 0.15)))
            var windscreen = Path()
            windscreen.move(to: CGPoint(x: w * 0.64, y: h * 0.16))
            windscreen.addLine(to: CGPoint(x: w * 0.73, y: h * 0.16))
            windscreen.addLine(to: CGPoint(x: w * 0.85, y: h * 0.40))
            windscreen.addLine(to: CGPoint(x: w * 0.64, y: h * 0.40))
            windscreen.closeSubpath()
            ctx.fill(windscreen, with: .color(Color(white: 0.15)))
            // Wheels.
            for x in [0.22, 0.76] {
                let r = h * 0.17
                let c = CGPoint(x: w * x, y: h * 0.80)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                         with: .color(Color(white: 0.08)))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.4, y: c.y - r * 0.4, width: r * 0.8, height: r * 0.8)),
                         with: .color(Color(white: 0.6)))
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
    }
}

// MARK: - HUD

private struct HUDBar: View {
    let player: PlayerSnapshot

    var body: some View {
        HStack(spacing: 10) {
            chip(player.rank.symbol, player.rank.title, Theme.accent)
                .help("Rank. Drive more miles to be promoted.")
            chip("road.lanes", "\(player.miles) mi", Theme.gold)
                .help("Miles: earned by clearing stops")
            chip("star.fill", "\(player.stars)", Theme.gold)
                .help("Stars earned")
            chip(batterySymbol, "Battery \(Int((player.charge * 100).rounded()))%", batteryColor)
                .help("Practise (press Check) to charge the house battery. Each day away drains 25%; "
                      + "let it run flat and your streak restarts.")
            if player.streak > 0 {
                chip("sun.max.fill", "\(player.streak)-day streak", .orange)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var batterySymbol: String {
        switch player.charge {
        case 0.875...: "battery.100percent"
        case 0.625...: "battery.75percent"
        case 0.375...: "battery.50percent"
        case 0.125...: "battery.25percent"
        default: "battery.0percent"
        }
    }

    private var batteryColor: Color {
        player.charge > 0.5 ? Theme.pass : (player.charge > 0.25 ? Theme.warn : Theme.fail)
    }

    private func chip(_ symbol: String, _ text: String, _ tint: Color) -> some View {
        Label {
            Text(text).font(Theme.hudFont)
        } icon: {
            Image(systemName: symbol).foregroundStyle(tint)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.white.opacity(0.06), in: Capsule())
    }
}

// MARK: - Leg panel

private struct LegPanel: View {
    let leg: Leg
    let stars: (String) -> Int?
    let isOpen: (Level) -> Bool
    let open: (Level) -> Void
    let close: () -> Void

    private var locked: Bool { leg.status == .locked }
    /// The first open level not cleared yet, else the first level.
    private var nextLevel: Level? {
        leg.levels.first { isOpen($0) && stars($0.id) == nil } ?? leg.levels.first
    }
    private var started: Bool { leg.levels.contains { stars($0.id) != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(leg.name).font(Theme.titleFont)
                    Text(leg.label).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark.circle.fill").font(.title3)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Close")
            }

            if !leg.briefing.isEmpty {
                Text(leg.briefing)
                    .font(.callout.italic())
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("On arrival: \(leg.briefing)")
            }
            if leg.status == .completed, let postcard = leg.postcard {
                PostcardView(postcard: postcard, compact: true)
            }

            section("Shell skills", leg.skills, symbol: "terminal")
            section("Concepts", leg.concepts, symbol: "lightbulb")

            Divider()

            levelList

            Button {
                if let nextLevel { open(nextLevel) }
            } label: {
                Label(locked ? "Locked" : (leg.status == .completed ? "Drive it again" : (started ? "Continue" : "Start this leg")),
                      systemImage: locked ? "lock.fill" : "arrow.right.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(locked || nextLevel == nil)

            if locked {
                Text("Clear the previous leg to unlock this one.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(width: 310)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.accent.opacity(0.4), lineWidth: 1))
    }

    @ViewBuilder private var levelList: some View {
        if leg.levels.isEmpty {
            Label("No stops on this leg yet: its levels haven't been written.", systemImage: "hourglass")
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(leg.levels.count) stops")
                    Spacer()
                    Text("\(leg.totalMiles) mi")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .textCase(.uppercase)

                ViewThatFits(in: .vertical) {
                    levelRows
                    ScrollView { levelRows }
                        .scrollIndicators(.visible)
                }
            }
        }
    }

    private var levelRows: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(leg.levels.enumerated()), id: \.element.id) { index, level in
                Button { open(level) } label: { levelRow(index: index, level: level) }
                    .buttonStyle(.plain)
                    .disabled(!isOpen(level))
            }
        }
    }

    private func levelRow(index: Int, level: Level) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(index + 1)")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .frame(width: 20, height: 20)
                .background(Theme.accent.opacity(0.3), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(level.title).font(.callout.weight(.semibold))
                Text(level.summary).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if let best = stars(level.id) {
                StarRow(count: best, size: 9)
            } else if !isOpen(level) {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Locked")
            } else {
                Image(systemName: level.type.symbol)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .help(level.type.displayName)
                    .accessibilityLabel("\(level.type.displayName) level")
            }
        }
        .padding(6)
        .contentShape(Rectangle())
        .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
        .opacity(isOpen(level) ? 1 : 0.55)
    }

    private func section(_ title: String, _ body: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .textCase(.uppercase)
            Text(body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
