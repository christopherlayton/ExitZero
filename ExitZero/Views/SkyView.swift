import SwiftUI

/// The atlas background: a desert sky that turns slowly from day to dusk to night to dawn (one
/// full day every `dayLength` seconds), with a sun and moon on an arc, stars that come out at
/// night, and a line of mesas along the horizon.
///
/// It holds still (at dusk) when the system "Reduce motion" setting is on, when the background
/// animation is switched off, while the window isn't active, and when `animated` is false
/// (e.g. while a level covers the atlas). The change is slow, so 10 frames a second is plenty.
struct SkyView: View {
    var animated = true
    /// Seconds for a full day and night.
    var dayLength: Double = 360
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.controlActiveState) private var activeState
    @AppStorage(Preferences.animatedBackground) private var animatedBackground = true
    private let stars = SkyStar.generate(count: 160, seed: 11)

    /// Where the sky holds when it isn't moving: early dusk.
    static let stillPhase = 0.22

    private var paused: Bool {
        !animated || reduceMotion || !animatedBackground || activeState == .inactive
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 10.0, paused: paused)) { context in
            let phase = paused ? Self.stillPhase
                : (context.date.timeIntervalSinceReferenceDate / dayLength).truncatingRemainder(dividingBy: 1)
            Canvas { ctx, size in
                draw(&ctx, size: size, phase: phase)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    // MARK: Drawing

    /// The sky's colours at a phase of the day: 0 noon, 0.25 dusk, 0.5 midnight, 0.75 dawn.
    static func colors(phase: Double) -> (top: Color, bottom: Color, night: Double) {
        let keys: [(Double, Color, Color, Double)] = [
            (0.00, Theme.dayTop, Theme.dayBottom, 0),
            (0.25, Theme.duskTop, Theme.duskBottom, 0.35),
            (0.40, Theme.nightTop, Theme.nightBottom, 1),
            (0.60, Theme.nightTop, Theme.nightBottom, 1),
            (0.75, Theme.duskTop, Theme.duskBottom, 0.35),
            (1.00, Theme.dayTop, Theme.dayBottom, 0),
        ]
        let p = phase - phase.rounded(.down)
        for i in 1..<keys.count where p <= keys[i].0 {
            let a = keys[i - 1], b = keys[i]
            let t = (p - a.0) / (b.0 - a.0)
            return (a.1.mixed(with: b.1, by: t), a.2.mixed(with: b.2, by: t), a.3 + (b.3 - a.3) * t)
        }
        return (Theme.dayTop, Theme.dayBottom, 0)
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, phase: Double) {
        let sky = Self.colors(phase: phase)
        let bounds = CGRect(origin: .zero, size: size)
        ctx.fill(Path(bounds), with: .linearGradient(Gradient(colors: [sky.top, sky.bottom]),
                                                     startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))

        // Stars fade in with the night.
        if sky.night > 0.05 {
            for star in stars {
                let rect = CGRect(x: star.x * size.width, y: star.y * size.height * 0.7,
                                  width: star.size, height: star.size)
                ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(star.brightness * sky.night)))
            }
        }

        // The sun by day and the moon by night travel the same arc, half a day apart.
        drawBody(&ctx, size: size, phase: phase, color: Theme.gold, radius: 34, glow: 0.35)
        drawBody(&ctx, size: size, phase: phase + 0.5, color: Color(white: 0.93), radius: 22, glow: 0.15)

        // Mesas on the horizon, darker at night.
        let horizon = size.height * 0.86
        var mesas = Path()
        mesas.move(to: CGPoint(x: 0, y: size.height))
        let profile: [(Double, Double)] = [(0, 0.02), (0.06, 0.02), (0.08, 0.09), (0.16, 0.09), (0.18, 0.03),
                                           (0.37, 0.03), (0.40, 0.12), (0.47, 0.12), (0.49, 0.05), (0.66, 0.05),
                                           (0.68, 0.10), (0.79, 0.10), (0.81, 0.02), (1, 0.02)]
        for (x, h) in profile {
            mesas.addLine(to: CGPoint(x: x * size.width, y: horizon - h * size.height * 0.5))
        }
        mesas.addLine(to: CGPoint(x: size.width, y: size.height))
        mesas.closeSubpath()
        ctx.fill(mesas, with: .color(Theme.mesa.mixed(with: .black, by: 0.35 + 0.5 * sky.night)))
    }

    private func drawBody(_ ctx: inout GraphicsContext, size: CGSize, phase: Double, color: Color,
                          radius: Double, glow: Double) {
        // Phase 0 is overhead; ±0.25 is on the horizon; beyond that it's below it.
        let p = phase - phase.rounded()   // -0.5…0.5
        guard abs(p) < 0.3 else { return }
        let angle = p * 2 * .pi           // -0.6π…0.6π around the top of the arc
        let x = size.width * (0.5 + 0.45 * sin(angle))
        let y = size.height * (0.88 - 0.72 * cos(angle))
        let c = CGPoint(x: x, y: y)
        let g = radius * 4
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - g, y: c.y - g, width: g * 2, height: g * 2)),
                 with: .radialGradient(Gradient(colors: [color.opacity(glow), color.opacity(0)]),
                                       center: c, startRadius: 0, endRadius: g))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)),
                 with: .color(color))
    }
}

private struct SkyStar {
    let x: Double, y: Double
    let size: Double
    let brightness: Double

    static func generate(count: Int, seed: UInt64) -> [SkyStar] {
        var rng = SplitMix64(seed: seed)
        return (0..<count).map { _ in
            let depth = Double.random(in: 0...1, using: &rng)
            return SkyStar(x: .random(in: 0...1, using: &rng), y: .random(in: 0...1, using: &rng),
                           size: 0.8 + depth * 1.8, brightness: 0.3 + depth * 0.6)
        }
    }
}
