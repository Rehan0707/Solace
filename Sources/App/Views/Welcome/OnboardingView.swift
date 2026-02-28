import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var sunExposure: SunExposureManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var currentPage = 0
    let onComplete: () -> Void
    
    private let totalPages = 5
    @State private var startAnimation = false
    
    private var isNight: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 20 || hour < 6
    }

    private var activeColor: Color {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<11: return .morningBottom
        case 11..<17: return .solaceYellow
        case 17..<20: return .eveningBottom
        default: return .solaceMoon
        }
    }
    
    private var ambientGradient: LinearGradient {
        LinearGradient(
            colors: [
                activeColor.opacity(0.12),
                Color.clear
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var body: some View {
        ZStack {
            // MARK: - Minimalist Background (Time Aware)
            TimeAwareBackground()
                .overlay(
                    Group {
                        if !isNight {
                            Color(hex: "FDFDFD").opacity(0.8)
                        }
                    }
                )
                .ignoresSafeArea()
            
            // MARK: - Content Layer
            VStack(spacing: 0) {
                // HEADER: Progress Bar & Skip
                HStack {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.15))
                                .frame(height: 3)

                            Capsule()
                                .fill(activeColor.opacity(0.8))
                                .frame(
                                    width: geo.size.width * CGFloat(currentPage + 1) / CGFloat(totalPages),
                                    height: 3
                                )
                                .animation(.easeOut(duration: 0.4), value: currentPage)
                        }
                    }
                    .frame(height: 3)
                    .padding(.trailing, 12)
                    
                    Spacer()
                    
                    Button("Skip") {
                        withAnimation(.easeOut(duration: 0.4)) {
                            hasCompletedOnboarding = true
                            onComplete()
                        }
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(isNight ? .white.opacity(0.7) : .primary.opacity(0.5))
                }
                .padding(.horizontal, 40)
                .padding(.top, 60)
                .padding(.bottom, 10)
                
                TabView(selection: $currentPage) {
                    OnboardingPage(
                        title: "Indoor living has changed our rhythms",
                        description: "Modern habits keep us inside, often missing the natural light signals our bodies crave.",
                        illustration: "house.fill",
                        secondaryIcon: "sun.max.fill",
                        color: activeColor
                    )
                    .tag(0)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Page 1 of 4: Indoor living affects our rhythm.")

                    OnboardingPage(
                        title: "Sunlight is more than just light",
                        description: "It provides the essential spectrum for Vitamin D, fueling your energy and mood.",
                        illustration: "sun.max.fill",
                        secondaryIcon: "sparkles",
                        color: activeColor,
                        isHighlight: true
                    )
                    .tag(1)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Page 2 of 4: Sunlight provides Vitamin D.")

                    OnboardingPage(
                        title: "The Silent Deficit of Glass",
                        description: "Common windows block nearly all the beneficial spectrum your body needs to thrive.",
                        illustration: "square.grid.3x3.fill",
                        secondaryIcon: "slash.circle",
                        color: activeColor
                    )
                    .tag(2)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Page 3 of 5: Windows block beneficial sunlight.")

                    VStack(spacing: 40) {
                        OnboardingPage(
                            title: "Tailored to Your Synthesis",
                            description: "Sunlight affects every body differently. Choose your skin type to ensure safe and effective guidance.",
                            illustration: "person.fill",
                            secondaryIcon: "sparkles",
                            color: activeColor
                        )
                        
                        SkinTypeSelectionView(selectedType: $sunExposure.skinType, color: activeColor)
                            .padding(.bottom, 40)
                    }
                    .tag(3)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Page 4 of 5: Choose your skin color.")

                    OnboardingPage(
                        title: "Find Your Natural Balance",
                        description: "Solace gently notices your sunlight moments, helping you reconnect with the day.",
                        illustration: "leaf.fill",
                        secondaryIcon: "heart.fill",
                        color: activeColor
                    )
                    .tag(4)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Page 5 of 5: Reconnect with the day using Solace.")
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .onChange(of: currentPage) { _, _ in
                    Haptics.soft()
                }
                
            }
            // NAVIGATION OVERLAY
            .overlay(alignment: .bottomTrailing) {
                navigationButtons
            }
        }
    }

    private var navigationButtons: some View {
        Group {
            if currentPage < totalPages - 1 {
                Button {
                    withAnimation(.easeOut(duration: 0.4)) {
                        currentPage += 1
                        Haptics.soft()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(activeColor.opacity(0.12))
                            .frame(width: 52, height: 52)
                            .overlay(
                                Circle()
                                    .stroke(activeColor.opacity(0.1), lineWidth: 1)
                            )
                        
                        Circle()
                            .fill(activeColor.gradient)
                            .frame(width: 44, height: 44)
                            .shadow(color: activeColor.opacity(0.3), radius: 6, y: 5)
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(.trailing, 30)
                .padding(.bottom, 24)
                .transition(.scale.combined(with: .opacity))
            } else {
                Button {
                    Haptics.success()
                    
                    // Request these immediately but without blocking the transition
                    NotificationManager.shared.requestPermission()
                    HealthKitManager.shared.requestAuthorization()
                    
                    // Delay the state shift slightly for a smoother UI response
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                            hasCompletedOnboarding = true
                            onComplete()
                        }
                    }
                    
                    // Background tasks
                    NotificationManager.shared.scheduleMorningSunReminder()
                    NotificationManager.shared.scheduleEveningWindDownReminder()
                } label: {
                    Text("Begin")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 150, height: 50)
                        .background(activeColor.gradient, in: Capsule())
                        .shadow(color: activeColor.opacity(0.3), radius: 10, y: 5)
                }
                .padding(.trailing, 30)
                .padding(.bottom, 32)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.4), value: currentPage)
    }
}

struct OnboardingPage: View {
    let title: String
    let description: String
    let illustration: String
    var secondaryIcon: String? = nil
    let color: Color
    var isHighlight: Bool = false

    @State private var animate = false

    private var isNight: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 20 || hour < 6
    }

    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Text Layer (Staggered)
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(-2)
                    .opacity(animate ? 1 : 0)
                    .offset(y: animate ? 0 : 20)
                
                Text(description)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 10)
                    .opacity(animate ? 1 : 0)
                    .offset(y: animate ? 0 : 15)
                    .animation(.easeOut(duration: 0.8).delay(0.15), value: animate)
            }
            .padding(.top, 20)
            .padding(.horizontal, 40)
            .frame(maxWidth: .infinity)
            
            Spacer()
            
            // MARK: - Illustration Field (Glow & Depth)
            ZStack {
                Circle()
                    .fill(color.opacity(0.08))
                    .frame(width: 220, height: 220)
                
                // Visual Icons (Stacked)
                ZStack {
                    Image(systemName: illustration)
                        .font(.system(size: 110, weight: .light))
                        .foregroundStyle(color.gradient.opacity(0.6))
                        .scaleEffect(animate ? 1.0 : 0.96)
                        .animation(.easeOut(duration: 0.6), value: animate)
                    
                    if let sec = secondaryIcon {
                        Image(systemName: sec)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(color.gradient)
                            .offset(x: 50, y: -45)
                            .shadow(color: color.opacity(0.2), radius: 10)
                    }
                }
                .scaleEffect(animate ? 1.0 : 0.7)
                .rotationEffect(.degrees(animate ? 0 : -10))
            }
            .padding(.bottom, 80)
            .opacity(animate ? 1 : 0)
            .animation(.easeOut(duration: 0.4).delay(0.3), value: animate)
            
            Spacer()
        }
        .onAppear {
            animate = true
        }
        .onDisappear {
            animate = false
        }
    }
}


// Support for hex colors if not already present
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
