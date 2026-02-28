import SwiftUI

struct SunstreakView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sunManager: SunExposureManager
    @EnvironmentObject private var navManager: NavigationManager

    @State private var animateIn = false
    @State private var breathe = false
    @State private var showInsight = false
    @State private var currentFactIndex = 0
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let sunWisdoms = [
        "Sunlight helps your body produce Vitamin D naturally.",
        "Morning light is best for your circadian rhythm.",
        "The sun’s light takes 8 minutes to reach your skin.",
        "Natural light improves your sleep quality tonight.",
        "5 minutes of sun can boost your serotonin levels.",
        "Sunlight regulates your body’s internal clock.",
        "Direct light is more powerful than window light.",
        "Sunshine is a gift from 93 million miles away."
    ]

    // MARK: - Safe derived state
    private var didCompleteToday: Bool {
        sunManager.didCompleteToday
    }

    private var streakCount: Int {
        sunManager.streakCount
    }

    var body: some View {
        ZStack {
            background

            VStack(spacing: 32) {
                headerView

                streakSummary

                continuityPresence

                lightMemoryCalendar

                motivationCard

                Spacer()
            }
            .padding(.horizontal, 22)
            .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 40 : 50)
            .opacity(animateIn ? 1 : 0)
            .offset(y: animateIn ? 0 : 20)
            .animation(.easeOut(duration: 0.7), value: animateIn)
        }
        .overlay(alignment: .top) {
            if showInsight {
                insightToast
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(100)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            animateIn = true
            breathe = true
        }
    }
}

// MARK: - Subviews
private extension SunstreakView {

    var background: some View {
        TimeAwareBackground()
    }

    var headerView: some View {
        HStack {
            Button { 
                dismiss() 
                navManager.switchToSummary()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.primary.opacity(0.8))
                }
            }

            Spacer()

            Text("A gentle rhythm")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.8))

            Spacer()

            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    currentFactIndex = (currentFactIndex + 1) % sunWisdoms.count
                    showInsight = true
                }
                
                Haptics.medium()
                
                // Auto-hide after 4 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    withAnimation {
                        showInsight = false
                    }
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: "sun.max.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 18, weight: .bold))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Current sunlight streak is \(streakCount) days")
            .accessibilityHint("Tap to view a new sunlight wisdom.")
        }
    }

    private var insightToast: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundColor(.yellow)
                .font(.system(size: 18, weight: .bold))
            
            Text(sunWisdoms[currentFactIndex])
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.primary.opacity(0.9))
                .multilineTextAlignment(.leading)
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        )
        .overlay(
            Capsule()
                .stroke(Color.orange.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .padding(.top, 60)
    }

    var streakSummary: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 120, height: 120)
                    .blur(radius: 20)
                
                Circle()
                    .stroke(Color.orange.opacity(0.3), lineWidth: 2)
                    .frame(width: 100, height: 100)
                
                VStack(spacing: 0) {
                    Text("\(streakCount)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.orange)
                    Text("DAYS")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.orange.opacity(0.8))
                }
            }
            
            VStack(spacing: 8) {
                Text("Nature's Rhythm")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.primary.opacity(0.9))
                
                Text("Consistent sun exposure helps align your internal clock and brighten your mood.")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
            }
        }
        .padding(.top, 10)
    }

    var continuityPresence: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Current Status")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
                Text(didCompleteToday ? "Daily Goal Met" : "Awaiting Sunlight")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(didCompleteToday ? .green : .orange)
            }
            
            Spacer()
            
            ZStack {
                Circle()
                    .fill(didCompleteToday ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
                    .frame(width: 44, height: 44)
                Image(systemName: didCompleteToday ? "checkmark.circle.fill" : "sun.max.fill")
                    .foregroundColor(didCompleteToday ? .green : .orange)
                    .font(.system(size: 22))
            }
        }
        .padding(24)
        .background(
            Blur(style: .systemUltraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 24))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    var lightMemoryCalendar: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Recent Light Memories")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                Spacer()
                Text("Last 14 Days")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }

            let days = Array(0..<14)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                ForEach(days, id: \.self) { index in
                    ZStack {
                        let isFilled = index < streakCount || (index == 0 && didCompleteToday)
                        Circle()
                            .fill(isFilled
                                ? Color.orange.opacity(0.5)
                                : Color.white.opacity(0.1))
                            .frame(width: 34, height: 34)
                        
                        if isFilled {
                            Circle()
                                .stroke(Color.orange, lineWidth: 1)
                                .frame(width: 40, height: 40)
                                .scaleEffect(breathe ? 1.05 : 1.0)
                                .animation(
                                    reduceMotion ? nil : .easeInOut(duration: 2).repeatForever(autoreverses: true),
                                    value: breathe
                                )
                        }
                    }
                    .accessibilityLabel("Day \(index + 1)")
                    .accessibilityValue(index < streakCount || (index == 0 && didCompleteToday) ? "Sunlight goal met" : "Goal pending")
                }
            }
        }
        .padding(24)
        .background(
            Blur(style: .systemUltraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 28))
        )
    }

    var motivationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(.yellow)
                Text("Mindful Returning")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }

            Text("Returning to the light each day, without the pressure of a goal, creates a sustainable harmony for your body.")
                .font(.system(size: 15))
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
        .padding(24)
        .background(
            Blur(style: .systemUltraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 28))
        )
    }
}

#Preview {
    NavigationStack {
        SunstreakView()
            .environmentObject(SunExposureManager())
    }
}
