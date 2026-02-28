import SwiftUI
import Combine

struct SleepInsightView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var navManager: NavigationManager

    @State private var breathe = false
    @State private var showHeader = false
    @State private var currentPhase: Phase = .arrival
    @State private var pulseScale: CGFloat = 1.0
    @State private var showWisdom = false
    @State private var currentWisdomIndex = 0

    private let sleepWisdoms = [
        "Lowering your room temperature helps you fall asleep faster.",
        "Blue light from screens can delay sleep by up to an hour.",
        "A consistent sleep schedule strengthens your body's rhythm.",
        "Your brain processes the day's memories while you sleep.",
        "Deep breathing tells your nervous system it's time to rest.",
        "Darkness triggers melatonin, your natural sleep hormone.",
        "Reading a physical book before bed can reduce stress quickly.",
        "Your body goes through 4-6 sleep cycles every single night."
    ]
    
    @AppStorage("sleep_breath_duration") private var breathDuration = 3
    @State private var isBreathing = false
    @State private var breathingPhase: BreathingPhase = .inhale
    @State private var timerCount = 3
    @State private var breathTimer: Timer?
    @State private var showSettings = false
    
    enum Phase: String, CaseIterable {
        case arrival = "Arrival"
        case breathing = "Deepen Breath"
        case releasing = "Releasing"
        case settling = "Settling"
        case resting = "Rest"
    }

    enum BreathingPhase: String {
        case inhale = "Inhale"
        case hold = "Hold"
        case exhale = "Exhale"
    }

    struct Star: Identifiable {
        let id = UUID()
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let opacity: Double
        let twinkleDuration: Double
        let layer: Int // 0 = far, 1 = mid, 2 = near
    }

    private let stars: [Star] = (0..<40).map { _ in
        Star(
            x: CGFloat.random(in: 0...1),
            y: CGFloat.random(in: 0...1),
            size: CGFloat.random(in: 1...3),
            opacity: Double.random(in: 0.2...0.7),
            twinkleDuration: Double.random(in: 3...6),
            layer: Int.random(in: 0...2)
        )
    }

    var body: some View {
        ZStack {
            // MARK: - Deep Space Background
            backgroundAtmosphere
            
            // MARK: - Parallax Stars
            starLayers
            
            VStack(spacing: 0) {
                header
                
                Spacer()
                
                // MARK: - Main Celestial Interaction
                // ORB SECTION
                ZStack {
                    celestialOrb
                    
                    if isBreathing {
                        VStack(spacing: 12) {
                            Text(breathingPhase.rawValue)
                                .font(.system(size: 24, weight: .semibold, design: .serif))
                                .foregroundColor(.white)
                                .transition(.opacity.combined(with: .scale))
                            
                            Text("\(timerCount)")
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                                .contentTransition(.numericText())
                        }
                    }
                    
                    if currentPhase == .resting {
                        VStack(spacing: 8) {
                            Image(systemName: "moon.fill")
                                .font(.system(size: 30))
                                .foregroundColor(.white.opacity(0.6))
                            
                            Text(Date().formatted(date: .omitted, time: .shortened))
                                .font(.system(size: 20, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.4))
                        }
                    }
                }
                
                Spacer()
                
                // MARK: - Reflection & Guidance
                // GUIDANCE SECTION
                VStack(spacing: 16) {
                    Text(currentPhase == .resting ? "SLEEP WELL" : 
                         (currentPhase == .breathing && isBreathing ? "RHYTHMIC BREATH" : currentPhase.rawValue.uppercased()))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(phaseColor)
                        .kerning(3)
                    
                    Text(promptText)
                        .font(.system(size: 19, weight: .medium, design: .serif))
                        .foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .frame(height: 80)
                        .id(currentPhase.rawValue + (isBreathing ? breathingPhase.rawValue : ""))
                        .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity))
                }
                
                Spacer()
                
                // MARK: - Primary Action
                // ACTION BUTTON
                ritualButton
            }
            .padding(.bottom, 40)
        }
        .overlay(alignment: .top) {
            if showWisdom {
                wisdomToast
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(100)
            }
        }
        .sheet(isPresented: $showSettings) {
            BreathSettingsView(duration: $breathDuration)
                .presentationDetents([.height(330)])
                .presentationBackground(.thinMaterial)
        }
        .onAppear {
            timerCount = breathDuration
            showHeader = true
            breathe = true
        }
        .onDisappear {
            breathTimer?.invalidate()
            AmbientAudioManager.shared.stop()
        }
    }
}

// MARK: - Subviews
private extension SleepInsightView {

    var backgroundAtmosphere: some View {
        ZStack {
            SolaceGradients.night
                .ignoresSafeArea()
            
            // Dynamic Phase Glow
            RadialGradient(
                colors: [phaseColor.opacity(currentPhase == .resting ? 0.2 : 0.35), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 500
            )
            .scaleEffect(breathe ? 1.25 : 0.95)
            .animation(.easeInOut(duration: isBreathing ? currentPhaseDuration : 8).repeatForever(autoreverses: true), value: breathe)
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
    }

    var starLayers: some View {
        ZStack {
            ForEach(stars) { star in
                Circle()
                    .fill(Color.white)
                    .frame(width: star.size, height: star.size)
                    .position(
                        x: UIScreen.main.bounds.width * star.x,
                        y: UIScreen.main.bounds.height * star.y
                    )
                    .opacity(star.opacity)
                    .blur(radius: star.layer == 0 ? 0.5 : 0)
                    .scaleEffect(breathe ? 1.1 : 0.9)
                    .animation(
                        .easeInOut(duration: star.twinkleDuration)
                        .repeatForever(autoreverses: true),
                        value: breathe
                    )
            }
        }
        .drawingGroup()
    }

    var header: some View {
        HStack {
            Button { 
                dismiss() 
                navManager.switchToSummary()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 44, height: 44)
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            Spacer()
            Text("Sleep Ritual")
                .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 24 : 16, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
                .kerning(2)
            Spacer()
            Button {
                showSettings = true
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 44, height: 44)
                    Image(systemName: "timer")
                        .foregroundColor(.white.opacity(0.8))
                        .font(.system(size: 18, weight: .bold))
                }
            }
            .accessibilityLabel("Breath settings")
        }
        .padding(.horizontal, 24)
        .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 40 : 0)
        .opacity(showHeader && currentPhase != .resting ? 1 : 0)
        .animation(.easeInOut, value: currentPhase)
    }

    var celestialOrb: some View {
        ZStack {
            // Breathing Aura
            Circle()
                .fill(phaseColor.opacity(currentPhase == .resting ? 0.08 : 0.15))
                .frame(width: 320, height: 320)
                .blur(radius: 50)
                .scaleEffect(breathe ? 1.2 : 0.85)
                .animation(.easeInOut(duration: isBreathing ? currentPhaseDuration : 6), value: breathe)
            
            Circle()
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
                .frame(width: 260, height: 260)
            
            // The Moon / Orb
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(currentPhase == .resting ? 0.3 : 0.95), 
                                     Color.white.opacity(currentPhase == .resting ? 0.1 : 0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 140, height: 140)
                    .shadow(color: phaseColor.opacity(0.5), radius: 40)
                
                // Shadow / Phase overlay
                Circle()
                    .fill(Color.black.opacity(currentPhase == .resting ? 0.9 : 0.75))
                    .offset(x: phaseOffset)
                    .frame(width: 140, height: 140)
                    .blur(radius: 5)
            }
            .mask(Circle())
            .scaleEffect(breathe ? 1.1 : 0.95)
            .animation(.easeInOut(duration: isBreathing ? currentPhaseDuration : 4), value: breathe)
            
            // Guide Ring
            Circle()
                .trim(from: 0, to: isBreathing ? CGFloat(timerCount) / CGFloat(phaseMaxTime) : (currentPhase == .resting ? 0 : 1))
                .stroke(
                    //AngularGradient(
                    //    colors: [.clear, phaseColor.opacity(0.4), .clear],
                    //    center: .center
                    //),
                    phaseColor.opacity(0.3),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round)
                )
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: timerCount)
        }
    }

    var guidanceSection: some View {
        VStack(spacing: 16) {
            Text(currentPhase.rawValue.uppercased())
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(phaseColor)
                .kerning(3)
            
            Text(promptText)
                .font(.system(size: 19, weight: .medium, design: .serif))
                .foregroundColor(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .frame(height: 80)
                .id(currentPhase)
                .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity))
        }
    }

    var ritualButton: some View {
        Button {
            if currentPhase == .breathing && !isBreathing {
                startBreathing()
            } else if isBreathing {
                stopBreathing()
            } else {
                advancePhase()
            }
        } label: {
            Text(buttonTitle)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 240, height: 58)
                .background(
                    Capsule()
                        .fill(phaseColor.opacity(0.15))
                        .overlay(Capsule().stroke(phaseColor.opacity(0.3), lineWidth: 1.5))
                        .shadow(color: phaseColor.opacity(0.1), radius: 10, y: 5)
                )
        }
        .buttonStyle(RitualButtonStyle())
        .opacity(currentPhase == .resting ? 0.6 : 1.0)
    }

    // MARK: - Logic Helpers

    var currentPhaseDuration: Double {
        Double(breathDuration)
    }

    var phaseMaxTime: Int {
        breathDuration
    }

    var phaseColor: Color {
        if isBreathing {
            switch breathingPhase {
            case .inhale: return .blue
            case .hold: return .indigo
            case .exhale: return .purple
            }
        }
        switch currentPhase {
        case .arrival: return .blue
        case .breathing: return .cyan
        case .releasing: return .indigo
        case .settling: return .purple
        case .resting: return .indigo
        }
    }

    var phaseOffset: CGFloat {
        switch currentPhase {
        case .arrival: return 60
        case .breathing: return 45
        case .releasing: return 30
        case .settling: return 15
        case .resting: return 0
        }
    }

    var promptText: String {
        if isBreathing {
            switch breathingPhase {
            case .inhale: return "Follow the glow. Breathe in slowly through your nose."
            case .hold: return "Pause. Let the stillness settle within you."
            case .exhale: return "Gently release. Let the tension melt away."
            }
        }
        switch currentPhase {
        case .arrival: return "Step away from the day. Find a quiet state of being."
        case .breathing: return "Let's deepen your relaxation with a guided ritual."
        case .releasing: return "You have let go of the day. You are ready for rest."
        case .settling: return "Rest is a gift. Let sleep find you naturally."
        case .resting:
            let hour = Calendar.current.component(.hour, from: Date())
            let greeting = (hour >= 20 || hour < 4) ? "Good Night." : "Rest Well."
            return "\(greeting) Sweet dreams. It's time to let the night take over."
        }
    }

    var buttonTitle: String {
        if isBreathing { return "Exit Breathing" }
        switch currentPhase {
        case .arrival: return "Begin Ritual"
        case .breathing: return "Start Breathing"
        case .releasing: return "Continue"
        case .settling: return "Go to Rest"
        case .resting: return "Finish"
        }
    }

    func startBreathing() {
        isBreathing = true
        AmbientAudioManager.shared.start(track: "sleep")
        runBreathingCycle()
    }

    func stopBreathing() {
        isBreathing = false
        breathTimer?.invalidate()
        breathe = false
        AmbientAudioManager.shared.stop()
        withAnimation { advancePhase() }
    }

    func runBreathingCycle() {
        breathingPhase = .inhale
        timerCount = breathDuration
        
        withAnimation(.easeInOut(duration: Double(breathDuration))) { breathe = true }
        
        startTimer {
            self.breathingPhase = .hold
            self.timerCount = self.breathDuration
            Haptics.rhythmicBreath(inhale: true)
            
            self.startTimer {
                self.breathingPhase = .exhale
                self.timerCount = self.breathDuration
                Haptics.rhythmicBreath(inhale: false)
                withAnimation(.easeInOut(duration: Double(self.breathDuration))) { self.breathe = false }
                
                self.startTimer {
                    self.runBreathingCycle()
                }
            }
        }
    }

    func startTimer(completion: @escaping () -> Void) {
        breathTimer?.invalidate()
        breathTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if self.timerCount > 1 {
                self.timerCount -= 1
            } else {
                self.breathTimer?.invalidate()
                completion()
            }
        }
    }

    func advancePhase() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) {
            if let index = Phase.allCases.firstIndex(of: currentPhase),
               index < Phase.allCases.count - 1 {
                currentPhase = Phase.allCases[index + 1]
            } else {
                dismiss()
                
                // GENTLE EXIT: Background the app after a tiny delay
                #if canImport(UIKit)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    UIControl().sendAction(#selector(URLSessionTask.suspend), to: UIApplication.shared, for: nil)
                }
                #endif
            }
        }
    }

    private var wisdomToast: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundColor(.yellow)
                .font(.system(size: 18, weight: .bold))
            
            Text(sleepWisdoms[currentWisdomIndex])
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.leading)
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.3), radius: 15, x: 0, y: 8)
        )
        .overlay(
            Capsule()
                .stroke(Color.yellow.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .padding(.top, 80)
    }
}

struct RitualButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(), value: configuration.isPressed)
    }
}

// MARK: - Breath Settings
struct BreathSettingsView: View {
    @Binding var duration: Int
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 24) {
            Capsule()
                .fill(Color.white.opacity(0.2))
                .frame(width: 40, height: 4)
                .padding(.top, 12)
            
            VStack(spacing: 8) {
                Text("Breathing Pace")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("Choose a rhythm that feels comfortable for you.")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 16) {
                ForEach([3, 4, 5, 6], id: \.self) { seconds in
                    Button {
                        duration = seconds
                        Haptics.selection()
                    } label: {
                        VStack(spacing: 4) {
                            Text("\(seconds)s")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                            Text("Pace")
                                .font(.system(size: 10, weight: .medium))
                                .opacity(0.6)
                        }
                        .frame(width: 65, height: 65)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(duration == seconds ? Color.blue : Color.primary.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Color.primary.opacity(duration == seconds ? 0.3 : 0.1), lineWidth: 1)
                                )
                        )
                        .foregroundColor(duration == seconds ? .white : .primary)
                    }
                }
            }
            .padding(.top, 8)
            
            // Suggestion text
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12))
                Text("3-3-3 is often best for entry-level relaxation")
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundColor(.blue.opacity(0.8))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.blue.opacity(0.1)))
            
            Spacer()
        }
        .padding(.horizontal, 24)
    }
}

#Preview {
    SleepInsightView()
}
