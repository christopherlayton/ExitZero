import SwiftUI

/// The step bar of a Long Haul: every step in order, with the ones whose checks all pass ticked,
/// the one in play highlighted and its one-line summary underneath. Steps are checked in order,
/// so a step counts as done only when it and every step before it pass.
struct LongHaulStepBar: View {
    let session: LevelSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let steps = session.steps
        let current = session.currentStep
        VStack(alignment: .leading, spacing: 6) {
            // Every title if they fit; otherwise numbers, with only the step in play named.
            ViewThatFits(in: .horizontal) {
                stepRow(allTitles: true)
                stepRow(allTitles: false)
            }
            if current <= steps.count {
                let step = steps[current - 1]
                Text("Step \(current) of \(steps.count): \(step.summary ?? step.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Label("Every step passes.", systemImage: "flag.checkered").font(.caption).foregroundStyle(Theme.pass)
            }
            if let cleared = session.stepJustCleared {
                Label("Step \(cleared) done. On to step \(cleared + 1).", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.pass)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.22))
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: session.stepsPassed)
    }

    private func stepRow(allTitles: Bool) -> some View {
        let steps = session.steps
        let current = session.currentStep
        return HStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                let number = index + 1
                let done = number <= session.stepsPassed
                let inPlay = number == current
                HStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(done ? Theme.pass : inPlay ? Theme.accent.opacity(0.35) : Color.white.opacity(0.08))
                            .frame(width: 22, height: 22)
                        if done {
                            Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.black)
                        } else {
                            Text("\(number)").font(.caption.weight(.semibold)).monospacedDigit()
                        }
                    }
                    if allTitles || inPlay {
                        Text(step.title)
                            .font(.callout.weight(inPlay ? .semibold : .regular))
                            .foregroundStyle(done || inPlay ? .primary : .secondary)
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                .help(step.title)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Step \(number), \(step.title)")
                .accessibilityValue(done ? "done" : inPlay ? "in progress" : "not started")
                if index < steps.count - 1 {
                    Rectangle()
                        .fill(done ? Theme.pass.opacity(0.7) : Color.white.opacity(0.15))
                        .frame(width: allTitles ? 24 : 18, height: 2)
                        .padding(.horizontal, 6)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
