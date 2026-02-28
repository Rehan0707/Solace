import SwiftUI
import Combine

struct SunSessionTimerView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sunExposure: SunExposureManager

    let minutes: Int

    @State private var remainingSeconds: Int = 0
    @State private var totalSeconds: Int = 0
    @State private var progress: Double = 0
    @State private var isRunning = false
    @State private var didFinish = false
    @State private var showCompletion = false
    @State private var showStreakCelebration = false
    @State private var showDailyStreakPulse = false
    @State private var showExitConfirmation = false
    @State private var showPercentage = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private let wisdoms = [
        "Let the warmth settle into your skin.",
        "Notice the gentle rhythm of your breath.",
        "The sun has been traveling 93 million miles to meet you.",
        "There is nowhere else you need to be right now.",
        "Feel the stillness of the air around you.",
        "Each moment of light is a gift to your well-being.",
        "The day is unfolding exactly as it should.",
        "Breath in the light, breathe out the noise."
    ]

    private var currentWisdom: String {
        let index = (remainingSeconds / 20) % wisdoms.count
        return wisdoms[index]
    }

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            backgroundLayer
            
            VStack(spacing: 32) {
                header
                
                Spacer()
                
                timerRing
                
                wisdomSection
                
                Spacer()
                
                if showCompletion {
                    completionView
                } else {
                    endButton
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
        }
        .onAppear {
            guard minutes > 0 else {
                dismiss()
                return
            }

            // 🚫 Prevent screen sleep during sun session
            UIApplication.shared.isIdleTimerDisabled = true

            totalSeconds = minutes * 60
            remainingSeconds = totalSeconds
            isRunning = true

            // Schedule a background notification just in case they leave the app
            NotificationManager.shared.scheduleSunReminder(
                title: "You're basically a sunflower now ✨",
                body: "Session complete! You've got enough sun to power a small desk lamp. Step inside! 🏠",
                afterMinutes: minutes
            )

            Haptics.soft()
        }
        .onDisappear {
            isRunning = false
            // ✅ Re-enable screen sleep
            UIApplication.shared.isIdleTimerDisabled = false
            NotificationManager.shared.cancel(id: "solace.sun.reminder")
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            if newPhase == .background && isRunning && !didFinish {
                // 🛑 TERMINATE: If the user leaves the app, the session is cancelled.
                // This ensures mindful presence is maintained.
                sunExposure.reset()
                dismiss()
            }
        }
        .onReceive(timer) { _ in
            guard isRunning, !didFinish else { return }

            if remainingSeconds > 0 {
                withAnimation(.linear(duration: 1.0)) {
                    remainingSeconds -= 1
                    progress = 1 - Double(remainingSeconds) / Double(totalSeconds)
                }
            } else {
                finishSession()
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            // 🍯 Solid base to prevent any transparency leaks
            Color(red: 0.98, green: 0.82, blue: 0.55)
                .ignoresSafeArea()

            LinearGradient(
                colors: backgroundGradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if showCompletion {
                SunShimmerView()
                    .transition(.opacity)
                    .allowsHitTesting(false)
            }

            if showDailyStreakPulse {
                DailyStreakPulseView()
                    .transition(.opacity)
                    .allowsHitTesting(false)
            }
            
            if showStreakCelebration {
                celebrationLayer
            }
        }
    }

    private var celebrationLayer: some View {
        ZStack {
            SoftConfettiView()
            DailyIntakeCelebrationView()
        }
        .transition(.opacity)
        .allowsHitTesting(false)
    }

    private var ringSize: CGFloat {
        UIDevice.current.userInterfaceIdiom == .pad ? 450 : 320
    }
    
    private var innerBlurSize: CGFloat {
        UIDevice.current.userInterfaceIdiom == .pad ? 420 : 300
    }
    
    private var strokeSize: CGFloat {
        UIDevice.current.userInterfaceIdiom == .pad ? 360 : 260
    }

    private var timerRing: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.orange.opacity(0.22),
                            Color.orange.opacity(0.10),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 40,
                        endRadius: UIDevice.current.userInterfaceIdiom == .pad ? 300 : 200
                    )
                )
                .frame(width: ringSize, height: ringSize)

            Circle()
                .fill(Color.orange.opacity(0.18))
                .frame(width: innerBlurSize, height: innerBlurSize)
                .blur(radius: 30)
                .scaleEffect(isRunning ? 1.04 : 1.0)
                .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: isRunning)

            Circle()
                .stroke(Color.orange.opacity(0.25), lineWidth: 14)
                .frame(width: strokeSize, height: strokeSize)
                .scaleEffect(isRunning ? 1.02 : 1.0)
                .animation(
                    reduceMotion ? nil : .easeInOut(duration: 8).repeatForever(autoreverses: true),
                    value: isRunning
                )

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    timerStrokeGradient,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: strokeSize, height: strokeSize)
                .shadow(color: Color.orange.opacity(0.3), radius: 10, x: 0, y: 0)
                .overlay(
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.white.opacity(0.15), lineWidth: 4)
                        .blur(radius: 2)
                        .rotationEffect(.degrees(-90))
                        .frame(width: strokeSize, height: strokeSize)
                )

            timerTextOverlay
        }
    }

    private var timerStrokeGradient: AngularGradient {
        AngularGradient(
            colors: [.orange, .yellow, .orange],
            center: .center
        )
    }

    private var timerTextOverlay: some View {
        VStack(spacing: UIDevice.current.userInterfaceIdiom == .pad ? 10 : 6) {
            if showPercentage {
                Text("\(Int(progress * 100))%")
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 90 : 60, weight: .medium, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(.primary.opacity(0.85))
                    .id("percentage")
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity.combined(with: .move(edge: .top))))

                Text("complete")
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 13, weight: .medium))
                    .foregroundColor(.primary.opacity(0.55))
                    .transition(.opacity)
            } else {
                Text(TimeFormatter.minutesAndSeconds(from: remainingSeconds))
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 90 : 60, weight: .medium, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(.primary.opacity(0.85))
                    .id("time")
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity.combined(with: .move(edge: .top))))

                Text("remaining")
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 13, weight: .medium))
                    .foregroundColor(.primary.opacity(0.55))
                    .transition(.opacity)
            }
        }
        .opacity(showCompletion ? 0 : 1)
    }

    private var wisdomSection: some View {
        VStack {
            if !showCompletion {
                Text(currentWisdom)
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 22 : 15, weight: .medium, design: .rounded))
                    .italic()
                    .foregroundColor(.orange.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity.combined(with: .move(edge: .top))))
                    .id(currentWisdom)
            }
        }
        .frame(height: 60)
    }

    // MARK: - Header
    private var header: some View {
        HStack {
            Button {
                if remainingSeconds > 0 && isRunning {
                    showExitConfirmation = true
                } else {
                    dismiss()
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .medium))
            }

            Spacer()

            Text("Sun Session")
                .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 28 : 20, weight: .bold, design: .rounded))

            Spacer()

            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                    showPercentage.toggle()
                }
                Haptics.light()
            } label: {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 24 : 18))
                    .foregroundStyle(.orange)
            }
            .accessibilityLabel(showPercentage ? "Show time remaining" : "Show percentage complete")
        }
        .foregroundStyle(.primary)
        .alert("End session early?", isPresented: $showExitConfirmation) {
            Button("Keep staying", role: .cancel) { }
            Button("End anyway", role: .destructive) {
                dismiss()
            }
        } message: {
            Text("This moment is for you, but it won't be added to your daily rhythm if you leave now.")
        }
    }

    // MARK: - End Button
    private var endButton: some View {
        Button {
            if remainingSeconds > 0 {
                showExitConfirmation = true
            } else {
                finishSession()
            }
        } label: {
            Text(remainingSeconds > 0 ? "Leave gently" : "Complete session")
                .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 16, weight: .semibold))
                .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 400 : .infinity)
                .frame(height: UIDevice.current.userInterfaceIdiom == .pad ? 64 : 54)
                .background(
                    Capsule()
                        .fill(
                            remainingSeconds > 0
                            ? Color.white.opacity(0.1)
                            : Color.orange.opacity(0.8)
                        )
                        .background(
                            Blur(style: .systemUltraThinMaterial)
                                .clipShape(Capsule())
                        )
                )
                .foregroundColor(remainingSeconds > 0 ? .primary.opacity(0.8) : .white)
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        }
        .padding(.bottom, UIDevice.current.userInterfaceIdiom == .pad ? 60 : 24)
    }

    // MARK: - Completion View
    private var completionView: some View {
        VStack(spacing: 12) {
            Image(systemName: "sun.max.fill")
                .rotationEffect(.degrees(showCompletion ? 0 : -10))
                .font(.system(size: 36))
                .foregroundStyle(.orange)
                .scaleEffect(showCompletion ? 1.05 : 0.95)
                .opacity(showCompletion ? 1 : 0)
                .animation(
                    .easeInOut(duration: 1.6),
                    value: showCompletion
                )

            Text("That feels complete for now")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .opacity(showCompletion ? 1 : 0)
                .animation(.easeIn(duration: 0.4).delay(0.1), value: showCompletion)

            Text("Let the warmth settle in.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .opacity(showCompletion ? 1 : 0)
                .animation(.easeIn(duration: 0.4).delay(0.2), value: showCompletion)
        }
        .transition(.opacity)
        .padding(.bottom, 24)
    }

    // MARK: - Finish
    private func finishSession() {
        guard !didFinish else { return }
        didFinish = true
        isRunning = false

        if remainingSeconds <= 0 {
            // ✅ Re-enable screen sleep now that session is over
            UIApplication.shared.isIdleTimerDisabled = false
            
            sunExposure.completeTodaySession()
            
            NotificationCenter.default.post(
                name: Notification.Name("SunSessionCompleted"),
                object: nil
            )
            
            Haptics.medium()
            Haptics.success()

            withAnimation(.easeInOut(duration: 0.8)) {
                showCompletion = true
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
                    showStreakCelebration = true
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(.easeInOut(duration: 1.4)) {
                    showDailyStreakPulse = true
                }
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(.easeOut(duration: 0.4)) {
                    showStreakCelebration = false
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
                withAnimation(.easeOut(duration: 0.6)) {
                    showDailyStreakPulse = false
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
                dismiss()
            }
        } else {
            // Manual early finish (if we somehow bypass the alert)
            dismiss()
        }
    }


    private var backgroundGradientColors: [Color] {
        let hour = Calendar.current.component(.hour, from: Date())

        // Morning golden hour
        if hour >= 6 && hour <= 10 {
            return [
                Color(red: 1.00, green: 0.75, blue: 0.45),
                Color(red: 1.00, green: 0.85, blue: 0.60),
                Color(red: 1.00, green: 0.92, blue: 0.75)
            ]
        }

        // Evening calm (amber → soft indigo)
        if hour >= 18 && hour <= 22 {
            return [
                Color(red: 0.92, green: 0.78, blue: 0.60),
                Color(red: 0.78, green: 0.70, blue: 0.85),
                Color(red: 0.65, green: 0.62, blue: 0.80)
            ]
        }

        // Default daylight (Vibrant Gold/Amber)
        return [
            Color(red: 1.00, green: 0.78, blue: 0.40),
            Color(red: 1.00, green: 0.86, blue: 0.55),
            Color(red: 1.00, green: 0.92, blue: 0.70)
        ]
    }
}

struct SunShimmerView: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: CGFloat.random(in: 8...16))
                    .offset(
                        x: CGFloat.random(in: -140...140),
                        y: CGFloat.random(in: -200...200)
                    )
                    .scaleEffect(animate ? 1.2 : 0.8)
                    .opacity(animate ? 0.9 : 0.3)
                    .animation(
                        .easeInOut(duration: Double.random(in: 2.5...4.0))
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.12),
                        value: animate
                    )
            }
        }
        .onAppear {
            animate = true
        }
        .ignoresSafeArea()
    }
}



struct DailyIntakeCelebrationView: View {
    @State private var appear = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [
                    Color.orange.opacity(0.18),
                    Color.orange.opacity(0.06),
                    Color.clear
                ],
                center: .center,
                startRadius: 60,
                endRadius: appear ? 280 : 140
            )
            .blur(radius: 40)
            .opacity(appear ? 1 : 0)
            .ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.orange)
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 12)
                    .animation(.easeOut(duration: 0.8), value: appear)

                Text("Daily intake complete")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 10)
                    .animation(.easeOut(duration: 0.6).delay(0.1), value: appear)

                HStack(spacing: 6) {
                    Image(systemName: "leaf.fill")
                        .foregroundColor(.green.opacity(0.7))
                    Text("Added to today’s rhythm")
                }
                .font(.system(size: 13, weight: .medium))
                .opacity(appear ? 0.65 : 0)
                .offset(y: appear ? 0 : 8)
                .animation(.easeOut(duration: 0.6).delay(0.25), value: appear)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) {
                appear = true
            }
            if !reduceMotion {
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            }
        }
    }
}

struct SoftConfettiView: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<14, id: \.self) { index in
                Group {
                    if index % 3 == 0 {
                        Circle()
                            .fill(Color.orange.opacity(0.5))
                            .frame(width: 5, height: 5)
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.15),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.orange.opacity(0.6))
                            .frame(width: 4, height: 10)
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.15),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                }
                .offset(
                    x: animate
                        ? CGFloat.random(in: -160...160)
                        : CGFloat.random(in: -40...40),
                    y: animate
                        ? CGFloat.random(in: 140...300)
                        : -60
                )
                .rotationEffect(.degrees(Double.random(in: -40...40)))
                .opacity(animate ? 0 : 0.8)
                .animation(
                    .easeOut(duration: Double.random(in: 1.8...2.6))
                        .delay(Double(index) * 0.05),
                    value: animate
                )
            }
        }
        .onAppear { animate = true }
        .ignoresSafeArea()
    }
}

struct DailyStreakPulseView: View {
    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.6
    @State private var appearOpacity: Double = 0.0

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.orange.opacity(0.3), lineWidth: 2)
                    .scaleEffect(pulseScale + CGFloat(i) * 0.3)
                    .opacity(pulseOpacity - Double(i) * 0.2)
            }
        }
        .opacity(appearOpacity)
        .onAppear {
            withAnimation(.easeIn(duration: 0.6)) {
                appearOpacity = 1.0
            }
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                pulseScale = 1.2
                pulseOpacity = 0.3
            }
        }
    }
}
#Preview {
    NavigationStack {
        SunSessionTimerView(minutes: 5)
            .environmentObject(SunExposureManager())
    }
}
