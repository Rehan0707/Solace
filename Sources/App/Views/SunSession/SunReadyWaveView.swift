import SwiftUI

struct SunReadyWaveView: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            // Glass background
            Blur(style: .systemUltraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )

            // Rhythmic Wave Animation
            HStack(spacing: 6) {
                ForEach(0..<12) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(
                            LinearGradient(
                                colors: [.orange.opacity(0.7), .yellow.opacity(0.5)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 4, height: animate ? CGFloat.random(in: 15...35) : 8)
                        .opacity(animate ? 0.8 : 0.3)
                        .animation(
                            .easeInOut(duration: Double.random(in: 0.8...1.5))
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.1),
                            value: animate
                        )
                }
            }
        }
        .onAppear {
            animate = true
        }
    }
}
