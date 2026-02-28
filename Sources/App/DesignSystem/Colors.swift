

import SwiftUI


extension Color {

    // MARK: - Brand Colors
    static let solaceGreen = Color(red: 0.35, green: 0.72, blue: 0.55)
    static let solaceYellow = Color(red: 0.98, green: 0.82, blue: 0.35)
    static let solaceBlue = Color(red: 0.35, green: 0.55, blue: 0.85)
    /// Soft moonlit dark (calm, non-harsh night tone)
    static let solaceMoon = Color(red: 0.38, green: 0.40, blue: 0.55)

    // MARK: - Background Gradients
    static let dayTop = Color(red: 0.96, green: 0.98, blue: 0.92)
    static let dayBottom = Color(red: 0.90, green: 0.96, blue: 0.88)

    static let nightTop = Color(red: 0.05, green: 0.07, blue: 0.15)
    static let nightBottom = Color(red: 0.10, green: 0.12, blue: 0.25)

    // MARK: - Time-of-Day Gradients (Semantic)
    static let morningTop = Color(red: 0.98, green: 0.92, blue: 0.80)   // warm peach
    static let morningBottom = Color(red: 0.99, green: 0.86, blue: 0.62)

    static let middayTop = Color(red: 0.99, green: 0.96, blue: 0.78)    // soft yellow
    static let middayBottom = Color(red: 0.98, green: 0.90, blue: 0.55)

    static let eveningTop = Color(red: 0.86, green: 0.80, blue: 0.95)   // lavender
    static let eveningBottom = Color(red: 0.60, green: 0.58, blue: 0.85)

    /// Moonlit night — dark but breathable
    static let deepNightTop = Color(red: 0.18, green: 0.20, blue: 0.32)
    static let deepNightBottom = Color(red: 0.10, green: 0.12, blue: 0.22)

    // MARK: - Accent Usage
    static let sunlightAccent = solaceYellow
    static let hydrationAccent = Color.blue
    static let sleepAccent = solaceMoon

    // MARK: - Utility
    static let cardBackground = Color.white.opacity(0.6)
    static let cardBackgroundDark = Color.black.opacity(0.35)
    static let cardBackgroundLight = Color.white.opacity(0.7)

    static func gradient(top: Color, bottom: Color) -> LinearGradient {
        LinearGradient(
            colors: [top, bottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
