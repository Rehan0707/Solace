import SwiftUI

enum SolaceGradients {

    /// Morning Golden Hour (5am - 11am) - Soft peach to warm gold
    static var morning: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1.00, green: 0.82, blue: 0.65), // Soft Peach
                Color(red: 1.00, green: 0.90, blue: 0.60), // Warm Honey
                Color(red: 1.00, green: 0.96, blue: 0.80)  // Morning Light
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Bright Midday (11am - 4pm) - High-clarity sky to soft cream
    static var midday: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.98, green: 0.88, blue: 0.60), // Sunbeam
                Color(red: 1.00, green: 0.94, blue: 0.75), // Bright Mist
                Color(red: 1.00, green: 0.98, blue: 0.90)  // Clarity
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Soft Evening / Sunset (4pm - 7pm) - Amber dusk to lavender
    static var evening: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1.00, green: 0.65, blue: 0.45), // Deep Amber
                Color(red: 0.85, green: 0.60, blue: 0.80), // Dusk Purple
                Color(red: 0.60, green: 0.55, blue: 0.85)  // Indigo Veil
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Calm Night (7pm - 5am) - Deep space indigo to obsidian
    static var night: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.08, green: 0.12, blue: 0.22), // Midnight Blue
                Color(red: 0.04, green: 0.06, blue: 0.12), // Deep Space
                Color(red: 0.02, green: 0.03, blue: 0.08)  // Obsidian
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Card background overlay (Glass cards)
    static var glassBackground: some View {
        ZStack {
            Color.white.opacity(0.03)
            Blur(style: .systemUltraThinMaterial)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }
}

struct TimeAwareBackground: View {
    var body: some View {
        let hour = Calendar.current.component(.hour, from: Date())
        
        ZStack {
            Group {
                if (5..<16).contains(hour) {
                    MeshBackground()
                } else if (16..<19).contains(hour) {
                    SolaceGradients.evening
                } else {
                    SolaceGradients.night
                }
            }
        }
        .ignoresSafeArea()
    }
}
