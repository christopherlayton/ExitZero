import SwiftUI

/// The bar above a Garage level's right pane: the two stages (the tool, then "now do it in the
/// shell") and how many goals are reached. (Ported from Sample Space's lab stage bar.)
struct GarageStageBar: View {
    let session: LevelSession

    var body: some View {
        HStack(spacing: 12) {
            Picker("Stage", selection: Bindable(session).garageStage) {
                Label("1  \(session.level.garage?.tool.title ?? "Tool")", systemImage: session.level.garage?.tool.symbol ?? "gearshape")
                    .tag(LevelSession.GarageStage.tool)
                Label("2  Now do it in the shell", systemImage: session.garageReady ? "terminal" : "lock.fill")
                    .tag(LevelSession.GarageStage.shell)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .help("The shell stage opens once every goal is reached")
            Spacer()
            Label("\(session.garageGoals.reached.count)/\(session.garageGoals.goals.count) goals", systemImage: "scope")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(session.garageGoals.allReached ? Theme.pass : .secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.black.opacity(0.3))
        .onChange(of: session.garageStage) { _, stage in
            if stage == .shell, !session.garageReady { session.garageStage = .tool }
        }
    }
}

/// Stage 1 of a Garage level: the tool, with the goals beside it.
struct GarageToolStage: View {
    let session: LevelSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var justReached: Int?

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                Group {
                    if let model = session.expansionEngine {
                        ExpansionEngineView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.pipelineGarage {
                        PipelineGarageView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.globGarden {
                        GlobGardenView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.permissionsPanel {
                        PermissionsPanelView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.redirectionPlumbing {
                        RedirectionPlumbingView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.exitCodeJunction {
                        ExitCodeJunctionView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.regexRoadSigns {
                        RegexRoadSignsView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.processTree {
                        ProcessTreeView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.pathFinder {
                        PathFinderView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    } else if let model = session.cronClock {
                        CronClockView(model: model)
                            .onChange(of: ReadingsKey(model.readings), initial: true) { _, key in feed(key.readings) }
                    }
                }
                .padding(18)
            }
            .frame(minWidth: 380, maxWidth: .infinity)
            Divider()
            GarageGoalsPanel(session: session, justReached: justReached)
                .frame(width: 250)
        }
    }

    private func feed(_ readings: [String: Double]) {
        let newly = session.updateGarage(readings: readings)
        guard let first = newly.first else { return }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.5)) { justReached = first }
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation { if justReached == first { justReached = nil } }
        }
    }
}

/// Compares readings so that NaN equals NaN.
struct ReadingsKey: Equatable {
    let readings: [String: Double]
    init(_ readings: [String: Double]) { self.readings = readings }
    static func == (a: Self, b: Self) -> Bool {
        a.readings.count == b.readings.count && a.readings.allSatisfy { key, value in
            guard let other = b.readings[key] else { return false }
            return value == other || (value.isNaN && other.isNaN)
        }
    }
}

/// The goals: reached ones ticked, the current one highlighted, then the hand-off.
struct GarageGoalsPanel: View {
    let session: LevelSession
    let justReached: Int?

    var body: some View {
        let tracker = session.garageGoals
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Goals", systemImage: "scope").font(.headline).foregroundStyle(Theme.accent)
                ForEach(Array(tracker.goals.enumerated()), id: \.offset) { index, goal in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: tracker.reached.contains(index) ? "checkmark.circle.fill"
                              : (tracker.current == index ? "circle.dashed" : "circle"))
                            .foregroundStyle(tracker.reached.contains(index) ? Theme.pass
                                             : (tracker.current == index ? Theme.gold : .secondary))
                            .scaleEffect(justReached == index ? 1.5 : 1)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(AttributedString.inlineMarkdown(goal.text))
                                .font(.callout.weight(tracker.current == index ? .semibold : .regular))
                                .fixedSize(horizontal: false, vertical: true)
                            if let detail = goal.detail, tracker.current == index || tracker.reached.contains(index) {
                                Text(AttributedString.inlineMarkdown(detail))
                                    .font(.caption).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(8)
                    .background(tracker.current == index ? Theme.gold.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(tracker.reached.contains(index) ? "Reached" : "Not reached")
                }
                if session.garageReady {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tracker.allReached ? "All goals reached." : "You've cleared this level before.")
                            .font(.callout.weight(.semibold)).foregroundStyle(Theme.pass)
                        Text("Now do it in the shell: the same thing, as a script you can run again.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button { session.garageStage = .shell } label: { Label("Now do it in the shell", systemImage: "arrow.right") }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(12)
                    .background(Theme.pass.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                } else {
                    Text("Reach every goal to open stage 2.").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.black.opacity(0.18))
    }
}
