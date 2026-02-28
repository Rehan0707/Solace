
import SwiftUI
import Combine

struct HydrationView: View {

    @EnvironmentObject private var hydrationManager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var navManager: NavigationManager
    // Isolated motion to prevent full view re-renders
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var animateIn = false
    @State private var showContextMessage = true
    @State private var breathPhase: Int = 0   // 0 = idle, 1 = breathe, 2 = sip

    @State private var rippleScale: CGFloat = 1.0
    @State private var rippleOpacity: Double = 0.0

    @State private var shimmerRotation: Double = 0
    @State private var shimmerIntensity: Double = 0.5
    
    @State private var showCelebration = false
    @State private var showGoalSettings = false

    var body: some View {
        ZStack {
            backgroundLayer

            VStack(spacing: 0) {
                headerView
                    .zIndex(10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        Spacer(minLength: 20)

                        mainContent

                        Spacer(minLength: 40)

                        NotificationTipView()

                        hintText
                            .padding(.bottom, 40)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .opacity(animateIn ? 1 : 0)
            .offset(y: animateIn ? 0 : 20)
            .animation(.easeOut(duration: 0.7), value: animateIn)
            
            if showCelebration {
                HydrationCelebrationView {
                    withAnimation {
                        showCelebration = false
                    }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            animateIn = true
            withAnimation(.linear(duration: 9).repeatForever(autoreverses: false)) {
                shimmerRotation = 360
            }
        }
        .onTapGesture {
            handleTap()
        }
        .onLongPressGesture {
            hydrationManager.removeGlass()
            Haptics.selection()
        }
        .onReceive(NotificationCenter.default.publisher(for: .init("HydrationGoalReached"))) { _ in
            withAnimation(.spring()) {
                showCelebration = true
            }
        }
        .sheet(isPresented: $showGoalSettings) {
            GoalSettingsView(
                currentGoalMl: hydrationManager.dailyGoalMl,
                currentSipSizeMl: hydrationManager.sipSizeMl
            ) { newGoal, newSipSize in
                hydrationManager.updateGoal(ml: newGoal)
                hydrationManager.updateSipSize(ml: newSipSize)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var backgroundLayer: some View {
        ZStack {
            TimeAwareBackground()
                .ignoresSafeArea()
            
            if isNight {
                IsolatedStarField()
            } else {
                IsolatedParallaxAmbientParticles()
            }
        }
    }

    private var mainContent: some View {
        VStack(spacing: 32) {
            ZStack {
                // Breathing ripple effect
                Circle()
                    .stroke(Color.blue.opacity(0.25), lineWidth: 24)
                    .scaleEffect(rippleScale)
                    .opacity(rippleOpacity)
                    .animation(.easeInOut(duration: 1.5), value: rippleOpacity)

                ParallaxWaterWaveView(progress: progress)
                    .frame(width: 210, height: 210)
                    .clipShape(Circle())
                    .opacity(0.8)

                waterCircle
                    .overlay(glassReflection)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Water Level")
            .accessibilityValue("\(hydrationManager.mlConsumed) of \(hydrationManager.dailyGoalMl) milliliters")
            .accessibilityHint("Tap to log a glass of water.")
            .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)

            ParallaxHydrationTitles(
                showContextMessage: showContextMessage,
                isNight: isNight,
                breathPhase: breathPhase,
                statusMessage: hydrationManager.statusMessage,
                streakCount: hydrationManager.streakCount,
                primaryColor: primaryColor,
                secondaryColor: secondaryColor
            )
        }
    }

    private func handleTap() {
        guard hydrationManager.mlConsumed < hydrationManager.dailyGoalMl else { return }

        // Instant log
        hydrationManager.addGlass()
        Haptics.fluidSip() // Much more tactile "plop" haptic
        
        showContextMessage = false
        
        // Quick visual feedback (ripple only)
        rippleScale = 1.0
        rippleOpacity = 0.25
        withAnimation(.easeOut(duration: 0.6)) {
            rippleScale = 1.4
            rippleOpacity = 0.0
        }

        // Brief shimmer pulse
        withAnimation(.easeInOut(duration: 0.4)) {
            shimmerIntensity = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeInOut(duration: 0.4)) {
                shimmerIntensity = 0.5
            }
        }
    }

    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button { 
                dismiss() 
                navManager.switchToSummary()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: UIDevice.current.userInterfaceIdiom == .pad ? 54 : 44)
                    Image(systemName: "chevron.left")
                        .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 22 : 18, weight: .medium))
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
            
            Text("Hydration")
                .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 28 : 20, weight: .bold, design: .rounded))
                .foregroundColor(primaryColor)
            
            Spacer()
            
            Button {
                showGoalSettings = true
                Haptics.selection()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: UIDevice.current.userInterfaceIdiom == .pad ? 54 : 44)
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 22 : 18))
                        .foregroundStyle(.blue.opacity(0.8))
                }
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Glass Reflection Overlay
    private var glassReflection: some View {
        ZStack {
            // Top highlight
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.15), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 140, height: 60)
                .offset(y: -70)
                .blur(radius: 5)
            
            // Side rim highlight
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.2), .clear, .white.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .padding(2)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Water Progress Circle
    private var waterCircle: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.20), lineWidth: 18)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(isNight ? 0.65 : 0.85),
                            Color.cyan.opacity(isNight ? 0.55 : 0.85)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(
                        lineWidth: 18,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.4), value: progress)

            // Shimmer overlay masked to progress circle
            Shimmer(intensity: shimmerIntensity)
                .frame(width: 240, height: 240)
                .rotationEffect(.degrees(shimmerRotation))
                .mask(
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                )

            VStack(spacing: 8) {
                Image(systemName: "drop.fill")
                    .font(.title)
                    .foregroundStyle(Color.blue.opacity(0.85))
                
                Text("\(hydrationManager.mlConsumed.formatted()) / \(hydrationManager.dailyGoalMl.formatted()) ml")
                    .font(.system(size: 18, weight: .bold, design: .rounded)) // Slightly smaller base size
                    .foregroundColor(primaryColor.opacity(0.9))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .frame(width: 200) // Wider to prevent the "2, 0" wrapping/clipping
            }
        }
        .frame(width: 240, height: 240)
    }

    // MARK: - Hint
    private var hintText: some View {
        Text("Tap anywhere when you take a sip · Long press to undo")
            .font(.footnote)
            .foregroundColor(secondaryColor)
    }

    // MARK: - Helpers
    private var progress: CGFloat {
        CGFloat(hydrationManager.mlConsumed) / CGFloat(hydrationManager.dailyGoalMl)
    }

    private var isNight: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 20 || hour < 6
    }

    private var primaryColor: Color {
        let hour = Calendar.current.component(.hour, from: Date())
        // Morning and Midday (6 AM - 5 PM) use black text for bright backgrounds
        return (6..<17).contains(hour) ? .black : .white
    }

    private var secondaryColor: Color {
        primaryColor.opacity(0.6)
    }

    private var backgroundColors: [Color] {
        let hour = Calendar.current.component(.hour, from: Date())

        // 🌅 Day
        if hour >= 6 && hour < 16 {
            return [
                Color.blue.opacity(0.18),
                Color.green.opacity(0.22)
            ]
        }

        // 🌆 Evening — calm blue dusk
        if hour >= 16 && hour < 20 {
            return [
                Color(red: 0.10, green: 0.18, blue: 0.35),
                Color(red: 0.06, green: 0.12, blue: 0.28)
            ]
        }

        // 🌙 Night — moonlit, readable (not black)
        return [
            Color(red: 0.08, green: 0.14, blue: 0.28),
            Color(red: 0.05, green: 0.10, blue: 0.22)
        ]
    }
}

// MARK: - Goal Settings View
struct GoalSettingsView: View {
    @State private var goalMl: Int
    @State private var sipSizeMl: Int
    let onSave: (Int, Int) -> Void
    @Environment(\.dismiss) private var dismiss
    
    init(currentGoalMl: Int, currentSipSizeMl: Int, onSave: @escaping (Int, Int) -> Void) {
        _goalMl = State(initialValue: currentGoalMl)
        _sipSizeMl = State(initialValue: currentSipSizeMl)
        self.onSave = onSave
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                TimeAwareBackground()
                
                ScrollView {
                    VStack(spacing: 48) {
                        // Section 1: Daily Goal
                        VStack(spacing: 24) {
                            VStack(spacing: 8) {
                                Text("Daily Hydration Goal")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                Text("How much water would you like to drink daily?")
                                    .font(.system(size: 15))
                                    .foregroundColor(.secondary)
                            }
                            
                            HStack(spacing: 30) {
                                adjustButton(icon: "minus.circle.fill") { if goalMl > 500 { goalMl -= 250; Haptics.selection() } }
                                
                                VStack(spacing: 4) {
                                    Text("\(goalMl)")
                                        .font(.system(size: 48, weight: .bold, design: .rounded))
                                    Text("Milliliters")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                                .frame(width: 160) // Slightly wider to prevent clipping
                                
                                adjustButton(icon: "plus.circle.fill") { if goalMl < 5000 { goalMl += 250; Haptics.selection() } }
                            }
                        }
                        
                        // Section 2: Sip Size
                        VStack(spacing: 24) {
                            VStack(spacing: 8) {
                                Text("Typical Glass Size")
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                Text("Amount added per tap.")
                                    .font(.system(size: 15))
                                    .foregroundColor(.secondary)
                            }
                            
                            HStack(spacing: 30) {
                                adjustButton(icon: "minus.circle.fill", size: 32) { if sipSizeMl > 50 { sipSizeMl -= 50; Haptics.selection() } }
                                
                                VStack(spacing: 2) {
                                    Text("\(sipSizeMl)")
                                        .font(.system(size: 32, weight: .bold, design: .rounded))
                                    Text("ml per sip")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                                .frame(width: 120)
                                
                                adjustButton(icon: "plus.circle.fill", size: 32) { if sipSizeMl < 1000 { sipSizeMl += 50; Haptics.selection() } }
                            }
                        }
                        
                        Spacer(minLength: 40)
                        
                        Button {
                            onSave(goalMl, sipSizeMl)
                            dismiss()
                            Haptics.success()
                        } label: {
                            Text("Save Changes")
                                .font(.system(size: 17, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Capsule().fill(Color.blue))
                                .foregroundColor(.white)
                                .shadow(color: .blue.opacity(0.3), radius: 10, y: 5)
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.top, 40)
                    .padding(.horizontal, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.primary)
                }
            }
        }
    }
    
    private func adjustButton(icon: String, size: CGFloat = 44, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size))
                .foregroundStyle(.blue.gradient.opacity(0.8))
        }
    }
}

// MARK: - Hydration Celebration View
struct HydrationCelebrationView: View {
    @State private var pop = false
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }
            
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.2))
                        .frame(width: 140, height: 140)
                        .scaleEffect(pop ? 1.2 : 0.8)
                    
                    Image(systemName: "drop.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                        .shadow(color: .blue.opacity(0.5), radius: 20)
                        .scaleEffect(pop ? 1.0 : 0.2)
                        .offset(y: pop ? 0 : 20)
                }
                
                VStack(spacing: 12) {
                    Text("Vitality Flowing")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("Your daily hydration goal is complete. Your body thanks you.")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                
                Button {
                    onDismiss()
                } label: {
                    Text("Stay Refreshing")
                        .font(.system(size: 16, weight: .bold))
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.blue))
                        .foregroundColor(.white)
                }
            }
            .padding(.vertical, 40)
            .background(
                RoundedRectangle(cornerRadius: 32)
                    .fill(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 32).stroke(Color.white.opacity(0.1), lineWidth: 1))
            )
            .padding(.horizontal, 24)
            .scaleEffect(pop ? 1.0 : 0.8)
            .opacity(pop ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                pop = true
            }
            Haptics.success()
        }
    }
}


// MARK: - StarField View
private struct StarField: View {
    @State private var stars: [Star] = (0..<20).map { _ in Star.random() }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(stars) { star in
                    Circle()
                        .fill(Color.white.opacity(0.8))
                        .frame(width: star.size, height: star.size)
                        .position(x: star.x * geo.size.width, y: star.y * geo.size.height)
                        .opacity(star.opacity)
                        .scaleEffect(star.pulse)
                        .animation(
                            Animation.easeInOut(duration: star.duration)
                                .repeatForever(autoreverses: true)
                                .delay(star.delay),
                            value: star.opacity
                        )
                }
            }
            .drawingGroup()
        }
    }

    private struct Star: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var size: CGFloat
        var opacity: Double
        var pulse: CGFloat
        var duration: Double
        var delay: Double

        static func random() -> Star {
            Star(
                x: CGFloat.random(in: 0...1),
                y: CGFloat.random(in: 0...1),
                size: CGFloat.random(in: 1...3),
                opacity: Double.random(in: 0.2...0.6),
                pulse: CGFloat.random(in: 0.8...1.2),
                duration: Double.random(in: 4...8),
                delay: Double.random(in: 0...4)
            )
        }
    }
}

// MARK: - Shimmer View
private struct Shimmer: View {
    var intensity: Double

    var body: some View {
        AngularGradient(
            gradient: Gradient(stops: [
                .init(color: Color.white.opacity(0.0), location: 0.0),
                .init(color: Color.white.opacity(0.3 * intensity), location: 0.45),
                .init(color: Color.white.opacity(0.7 * intensity), location: 0.5),
                .init(color: Color.white.opacity(0.3 * intensity), location: 0.55),
                .init(color: Color.white.opacity(0.0), location: 1.0),
            ]),
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )
        .blendMode(.screen)
    }
}

// MARK: - Notification Education Tip
struct NotificationTipView: View {
    @AppStorage("hasSeenNotificationTip") private var hasSeenNotificationTip = false
    @State private var isVisible = true
    
    var body: some View {
        if !hasSeenNotificationTip && isVisible {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.2))
                        .frame(width: 36, height: 36)
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.blue.gradient)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text("Log from Lock Screen")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(primaryColor.opacity(0.95))
                    
                    Text("Long-press any notification to log a glass instantly without opening the app.")
                        .font(.system(size: 12))
                        .foregroundColor(secondaryColor)
                        .fixedSize(horizontal: false, vertical: true)
                        
                    Button {
                        // Check permissions first!
                        UNUserNotificationCenter.current().getNotificationSettings { settings in
                            DispatchQueue.main.async {
                                if settings.authorizationStatus == .authorized {
                                    scheduleTestNotification()
                                } else if settings.authorizationStatus == .notDetermined {
                                    NotificationManager.shared.requestPermission()
                                    // Try scheduling after a short delay for the user to tap "Allow"
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                        scheduleTestNotification()
                                    }
                                } else {
                                    // Denied
                                    print("DEBUG: Notifications denied.")
                                }
                            }
                        }
                    } label: {
                        Text("Try it (Send in 5s)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.blue.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color.blue.opacity(0.15))
                                    .overlay(Capsule().stroke(Color.blue.opacity(0.3), lineWidth: 1))
                            )
                    }
                    .padding(.top, 4)
                }
                
                Spacer()
                
                Button {
                    withAnimation(.spring()) {
                        isVisible = false
                        hasSeenNotificationTip = true
                    }
                    Haptics.selection()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(primaryColor.opacity(0.4))
                        .padding(8)
                        .background(Circle().fill(primaryColor.opacity(0.05)))
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(.ultraThinMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(primaryColor.opacity(0.1), lineWidth: 1))
            )
            .padding(.horizontal, 24)
            .padding(.bottom, 60)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
    
    private func scheduleTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Time for a sip? 💧"
        content.body = "Long-press this notification to log it instantly! ✨"
        content.sound = .default
        content.categoryIdentifier = "solace.category.hydration"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: "solace.test.interactive", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { _ in }
    }

    private var primaryColor: Color {
        let hour = Calendar.current.component(.hour, from: Date())
        return (6..<17).contains(hour) ? .black : .white
    }

    private var secondaryColor: Color {
        primaryColor.opacity(0.6)
    }
}

// MARK: - Ambient Particles (Daytime)
private struct AmbientParticles: View {
    let tilt: Double
    @State private var particles: [Particle] = (0..<15).map { _ in Particle.random() }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(particles) { particle in
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: particle.size, height: particle.size)
                        .position(x: particle.x * geo.size.width, y: particle.y * geo.size.height)
                        .offset(x: CGFloat(tilt * particle.speed * 20)) // Parallax based on speed
                        .blur(radius: 1)
                        .opacity(particle.opacity)
                        .animation(
                            Animation.easeInOut(duration: particle.duration)
                                .repeatForever(autoreverses: true)
                                .delay(particle.delay),
                            value: particle.opacity
                        )
                }
            }
            .drawingGroup()
        }
    }

    private struct Particle: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var size: CGFloat
        var opacity: Double
        var duration: Double
        var delay: Double
        var speed: Double // For parallax

        static func random() -> Particle {
            Particle(
                x: CGFloat.random(in: 0...1),
                y: CGFloat.random(in: 0...1),
                size: CGFloat.random(in: 2...6),
                opacity: Double.random(in: 0.1...0.3),
                duration: Double.random(in: 6...12),
                delay: Double.random(in: 0...5),
                speed: Double.random(in: 0.5...2.0)
            )
        }
    }
}

// MARK: - Isolated Parallax Components

private struct IsolatedStarField: View {
    var body: some View {
        StarField()
            .ignoresSafeArea()
    }
}

private struct IsolatedParallaxAmbientParticles: View {
    @StateObject private var motion = MotionManager()
    var body: some View {
        AmbientParticles(tilt: motion.roll)
            .ignoresSafeArea()
    }
}

private struct ParallaxWaterWaveView: View {
    let progress: CGFloat
    @StateObject private var motion = MotionManager()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        WaterWaveView(progress: progress, color: .blue, tilt: motion.roll)
            .rotation3DEffect(.degrees(reduceMotion ? 0 : motion.roll * 8), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(reduceMotion ? 0 : motion.pitch * 5), axis: (x: 1, y: 0, z: 0))
    }
}

private struct ParallaxHydrationTitles: View {
    let showContextMessage: Bool
    let isNight: Bool
    let breathPhase: Int
    let statusMessage: String
    let streakCount: Int
    let primaryColor: Color
    let secondaryColor: Color
    
    @StateObject private var motion = MotionManager()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        VStack(spacing: 8) {
            if streakCount > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.orange.gradient)
                    Text("\(streakCount) Day Streak")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(primaryColor.opacity(0.8))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.1))
                .clipShape(Capsule())
                .padding(.bottom, 4)
            }

            Text(showContextMessage
                 ? "Your body just soaked up sunlight"
                 : (isNight ? "A quiet moment of hydration" : "A moment of hydration"))
            .font(.system(size: 18, weight: .semibold, design: .rounded))
            .foregroundColor(primaryColor.opacity(0.9))

            Text(
                breathPhase == 1
                ? "Take a breath"
                : breathPhase == 2
                    ? "Now take a sip"
                    : statusMessage
            )
            .font(.system(size: 14, weight: .medium, design: .rounded))
            .foregroundColor(secondaryColor)
            .animation(.easeInOut(duration: 0.4), value: breathPhase)
        }
        .offset(x: CGFloat(reduceMotion ? 0 : motion.roll * 10), y: CGFloat(reduceMotion ? 0 : motion.pitch * 5))
    }
}

#Preview {
    HydrationView()
        .environmentObject(HydrationManager())
        .environmentObject(NavigationManager.shared)
        .environmentObject(SunExposureManager())
}

