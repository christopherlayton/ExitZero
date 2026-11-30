import AppKit
import SwiftUI

/// Shared colours and type for the road-trip look: a desert sky that turns from day to dusk to
/// night, a tarmac road with a painted centre line, and a terminal-dark editor.
enum Theme {
    // Sky (SkyView blends between these through the day)
    static let dayTop = Color(red: 0.36, green: 0.62, blue: 0.86)
    static let dayBottom = Color(red: 0.93, green: 0.80, blue: 0.62)
    static let duskTop = Color(red: 0.22, green: 0.18, blue: 0.42)
    static let duskBottom = Color(red: 0.96, green: 0.52, blue: 0.36)
    static let nightTop = Color(red: 0.03, green: 0.05, blue: 0.13)
    static let nightBottom = Color(red: 0.10, green: 0.10, blue: 0.24)
    static let mesa = Color(red: 0.62, green: 0.32, blue: 0.22)
    static let sand = Color(red: 0.86, green: 0.68, blue: 0.46)

    // Road
    static let tarmac = Color(red: 0.17, green: 0.17, blue: 0.19)
    static let roadEdge = Color(red: 0.32, green: 0.31, blue: 0.30)
    static let centreLine = Color(red: 1.0, green: 0.82, blue: 0.30)

    /// The van's teal, used for focus, selection and links.
    static let accent = Color(red: 0.30, green: 0.80, blue: 0.78)
    static let gold = Color(red: 1.0, green: 0.78, blue: 0.32)

    // Code and terminal
    static let editorBackground = Color(red: 0.07, green: 0.07, blue: 0.09)
    static let gutterBackground = Color(red: 0.10, green: 0.10, blue: 0.12)
    static let codeText = Color(red: 0.90, green: 0.91, blue: 0.88)
    static let pass = Color(red: 0.40, green: 0.85, blue: 0.50)
    static let fail = Color(red: 1.00, green: 0.45, blue: 0.42)
    static let warn = Color(red: 1.00, green: 0.75, blue: 0.30)
    static let codeFont = Font.system(size: 13, design: .monospaced)

    static let hudFont = Font.system(.callout, design: .rounded).weight(.semibold)
    static let titleFont = Font.system(.title2, design: .rounded).weight(.bold)
}

extension Color {
    /// Mixes two colours in sRGB, `t` from 0 (all `self`) to 1 (all `other`).
    func mixed(with other: Color, by t: Double) -> Color {
        let a = NSColor(self).usingColorSpace(.sRGB) ?? .black
        let b = NSColor(other).usingColorSpace(.sRGB) ?? .black
        let t = min(max(t, 0), 1)
        return Color(.sRGB,
                     red: a.redComponent + (b.redComponent - a.redComponent) * t,
                     green: a.greenComponent + (b.greenComponent - a.greenComponent) * t,
                     blue: a.blueComponent + (b.blueComponent - a.blueComponent) * t,
                     opacity: a.alphaComponent + (b.alphaComponent - a.alphaComponent) * t)
    }
}
