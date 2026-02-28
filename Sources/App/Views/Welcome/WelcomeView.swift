import SwiftUI

struct WelcomeView: View {
    let onStart: () -> Void

    @State private var appear = false
    @State private var breathe = false

    private var isNight: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 20 || hour < 6
    }

    var body: some View {
        ZStack {
           
            TimeAwareBackground()
                .overlay(
                    // Soften daytime gradients only
                    Group {
                        if !isNight {
                            Color.white.opacity(0.4)
                        }
                    }
                )
                .ignoresSafeArea()
            
            // Subtle grain/paper effect (only in day)
            if !isNight {
                Color.white.opacity(0.3)
                    .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                Spacer()

                // MARK: - Official Solace Logo
                Image("solace_logo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 280)
                    .shadow(color: (isNight ? Color.black : Color(hex: "4A5D4A")).opacity(0.05), radius: 20)
                    .scaleEffect(appear ? 1.0 : 0.92)
                    .scaleEffect(breathe ? 1.03 : 0.98)
                    .opacity(appear ? 1 : 0)
                    .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: breathe)
                    .animation(.spring(response: 0.8, dampingFraction: 0.8), value: appear)

                // MARK: - Title & Tagline
                VStack(spacing: 16) {
                    Text("Welcome to Solace")
                        .font(.system(size: 36, weight: .medium, design: .serif))
                        .foregroundColor(isNight ? .white : Color(hex: "4A5D4A")) // Dynamic color

                    Text("Find balance in every day.")
                        .font(.system(size: 19, weight: .regular, design: .rounded))
                        .foregroundColor(isNight ? .white.opacity(0.7) : Color(hex: "4A5D4A").opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                .padding(.horizontal, 40)
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 15)
                .animation(.easeOut(duration: 0.8).delay(0.2), value: appear)

                Spacer()

                // MARK: - Get Started CTA
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onStart()
                } label: {
                    Text("Get Started")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: "8BA88B"), Color(hex: "6D8A6D")],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .shadow(color: Color(hex: "6D8A6D").opacity(0.3), radius: 12, y: 6)
                        )
                        .padding(.horizontal, 44)
                }
                .buttonStyle(ScaleButtonStyle())
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 20)
                .animation(.spring(response: 0.8, dampingFraction: 0.8).delay(0.4), value: appear)

                Spacer()
                    .frame(height: 60)
            }
        }
        .onAppear {
            appear = true
            breathe = true
        }
    }
}

// MARK: - Interactive Button Style
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

#Preview {
    WelcomeView(onStart: {})
}
