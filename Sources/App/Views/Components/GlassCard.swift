import SwiftUI


struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 16, x: 0, y: 8)
    }
}
#Preview {
    GlassCard {
        VStack(spacing: 12) {
            Text("Glass Card")
                .font(.headline)
            Text("Used across Solace UI")
                .font(.caption)
        }
    }
    .padding()
    .background(Color.gray.opacity(0.2))
}
