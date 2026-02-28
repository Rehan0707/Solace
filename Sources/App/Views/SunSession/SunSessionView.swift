import SwiftUI
import Combine


struct SunSessionView: View {
    let onSessionComplete: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var navManager: NavigationManager
    
    @StateObject private var camera = CameraLightAnalyzer()
    @EnvironmentObject private var exposure: SunExposureManager
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var showTimer = false
    @State private var showLockedConfirmation = false
    @State private var showCelebration = false
    @State private var showNotifications = false
    @State private var showSunscreen = false
    
    private var isMeasuring: Bool {
        !exposure.canStartSession && exposure.suggestedMinutes == 0
    }
    
    private var isLocked: Bool {
        exposure.lockedMinutes != nil
    }
    
    private var statusText: String {
        if isNight {
            return "The sun has set — this is a time for rest, not light."
        }

        if exposure.didCompleteToday {
            return "You’ve already welcomed sunlight today"
        }

        if case .invalid = camera.lightState {
            if camera.confidence < 0.1 {
                return "Camera seems covered or it’s too dark"
            }
            return "Finding the natural light around you…"
        }

        if isIndoorLight {
            return "You’re indoors — step into open, direct sunlight"
        }

        if exposure.canStartSession {
            return "Sunlight confirmed — take your time"
        }

        if camera.confidence > 0.7 {
            return exposure.message // Use the manager's specific feedback
        }

        return "Hold steady — sensing the sun's rhythm…"
    }

    private var isNight: Bool {
        let hour = exposure.isDebugMode ? (exposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
        return hour >= 20 || hour < 6
    }

    private var isIndoorLight: Bool {
        if case .indoor = camera.lightState { return true }
        return false
    }

    private var isWindowLight: Bool {
        if case .window = camera.lightState { return true }
        return false
    }

    private var isSensingLight: Bool {
        camera.isMeasuring && !isIndoorLight && !isWindowLight && !exposure.canStartSession && !isNight
    }

    
    
    var body: some View {
        ZStack {
            if showCelebration {
                ZStack {
                    Color.black.opacity(0.03)
                        .ignoresSafeArea()

                    ZStack {
                        Circle()
                            .stroke(
                                Color.orange.opacity(0.35),
                                lineWidth: 2
                            )
                            .frame(width: 140, height: 140)
                            .scaleEffect(showCelebration ? 1.6 : 0.6)
                            .opacity(showCelebration ? 0.0 : 0.8)
                            .animation(.easeInOut(duration: 0.8), value: showCelebration)

                        Circle()
                            .fill(Color.orange.opacity(0.18))
                            .frame(width: 110, height: 110)
                            .blur(radius: 12)

                        VStack(spacing: 8) {
                            Image(systemName: "sun.max.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(.orange)
                                .scaleEffect(showCelebration ? 1.0 : 0.85)
                                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showCelebration)

                            Text("Sunlight noticed")
                                .font(.system(size: 17, weight: .semibold, design: .rounded))

                            Text("A gentle moment added to your rhythm")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(28)
                    .background(
                        Blur(style: .systemUltraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 26))
                    )
                }
            }

            // 🌅 Night star field (subtle, Apple-style)
            if isNight {
                StarFieldView()
            }

            // 🌅 Time-aware background
            TimeAwareBackground()
                .overlay(isNight ? Color.clear : Color.orange.opacity(0.03))
                .ignoresSafeArea()

            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    
                    // Top bar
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
                            }
                        }
                        
                        Spacer()
                        
                        Text("Sun Session")
                            .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 28 : 20, weight: .bold, design: .rounded))
                        
                        Spacer()
                        
                        Button(action: {
                            showNotifications = true
                            Haptics.medium()
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.orange.opacity(0.1))
                                    .frame(width: UIDevice.current.userInterfaceIdiom == .pad ? 54 : 44)
                                
                                ZStack(alignment: .topTrailing) {
                                    Image(systemName: "bell.fill")
                                        .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 22 : 18))
                                        .foregroundStyle(.orange.opacity(0.8))
                                    
                                    if !NotificationManager.shared.messages.isEmpty {
                                        Circle()
                                            .fill(.red)
                                            .frame(width: 8, height: 8)
                                            .offset(x: 2, y: -2)
                                    }
                                }
                            }
                        }
                        .accessibilityLabel("View notifications")
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 40 : 0)
                    
                    // 🌞 Sun ring
                    ZStack {
                        let ringBaseSize: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 420 : 300

                        // 🔆 Dynamic Halo
                        Circle()
                            .fill(
                                AngularGradient(
                                    colors: [.orange.opacity(0.15), .yellow.opacity(0.1), .orange.opacity(0.15)],
                                    center: .center
                                )
                            )
                            .frame(width: ringBaseSize, height: ringBaseSize)
                            .rotationEffect(.degrees(exposure.canStartSession ? 360 : 0))
                            .animation(
                                exposure.canStartSession
                                ? .linear(duration: 20).repeatForever(autoreverses: false)
                                : .default,
                                value: exposure.canStartSession
                            )
                            .opacity(exposure.canStartSession ? 0.75 : 0.12)

                        // Orange glow, opacity logic updated
                        Circle()
                            .fill(
                                isNight
                                ? Color.blue.opacity(0.08)
                                : Color.orange.opacity(exposure.canStartSession ? 0.35 : 0.12)
                            )
                            .frame(width: ringBaseSize * 0.93, height: ringBaseSize * 0.93)
                            .blur(radius: UIDevice.current.userInterfaceIdiom == .pad ? 40 : 25)
                            .scaleEffect(exposure.canStartSession ? 1.1 : (isSensingLight ? 1.05 : 1.0))
                            .opacity(
                                exposure.canStartSession
                                    ? 1.0
                                    : (isIndoorLight ? 0.25 : (isSensingLight ? 0.85 : 0.45))
                            )
                            .shadow(color: .orange.opacity(exposure.canStartSession ? 0.4 : 0), radius: 30)
                            .animation(
                                isSensingLight
                                    ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
                                    : .spring(response: 0.6, dampingFraction: 0.7),
                                value: isSensingLight
                            )
                        
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 2)
                            .frame(width: ringBaseSize * 0.76, height: ringBaseSize * 0.76)
                        
                        // Orange ring stroke, opacity logic updated
                        Circle()
                            .stroke(
                                isNight
                                ? Color.white.opacity(0.14)
                                : Color.orange.opacity(
                                    exposure.canStartSession ? 0.35 :
                                        (isIndoorLight ? 0.08 : 0.15)
                                ),
                                lineWidth: UIDevice.current.userInterfaceIdiom == .pad ? 20 : 14
                            )
                            .frame(width: ringBaseSize * 0.81, height: ringBaseSize * 0.81)
                        
                        // Number & "Waiting for sunlight" state
                        VStack(spacing: 4) {
                            if exposure.didCompleteToday {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 72 : 48))
                                    .foregroundStyle(.green.opacity(0.8))
                                Text("Completed")
                                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 13, weight: .medium))
                                    .foregroundColor(.secondary)
                            } else if exposure.canStartSession {
                                Text("\(exposure.suggestedMinutes)")
                                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 90 : 60, weight: .medium, design: .rounded))
                                    .foregroundColor(.primary)
                                    .accessibilityLabel("\(exposure.suggestedMinutes) minutes of sunlight")
                                    .transition(.scale.combined(with: .opacity))
                                    .animation(.interpolatingSpring(stiffness: 180, damping: 16), value: exposure.canStartSession)
                                    .accessibilityAddTraits(.isHeader)
                            } else {
                                Text("—")
                                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 72 : 48, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .accessibilityLabel("0 minutes of sunlight")
                                    .transition(.scale.combined(with: .opacity))
                                    .animation(.interpolatingSpring(stiffness: 180, damping: 16), value: exposure.canStartSession)
                                    .accessibilityAddTraits(.isHeader)
                                Text(isWindowLight ? "Window light — step into actual sun" : (isIndoorLight ? "Step into direct sunlight" : "Sensing sunlight…"))
                                    .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 13))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .scaleEffect(exposure.canStartSession ? 1.04 : 1.0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: exposure.canStartSession)
                        .onChange(of: exposure.canStartSession) {
                            if exposure.canStartSession {
                                Haptics.soft()

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                        showCelebration = true
                                    }
                                }

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                                    withAnimation {
                                        showCelebration = false
                                    }
                                }
                            }
                        }
                    }
                    .shadow(
                        color: Color.orange.opacity(exposure.canStartSession ? 0.25 : 0.12),
                        radius: exposure.canStartSession ? 30 : 15,
                        x: 0,
                        y: 8
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Sunlight Detection Ring")
                    .accessibilityValue(
                        exposure.didCompleteToday ? "Goal completed" : 
                        (exposure.canStartSession ? "\(exposure.suggestedMinutes) minutes recommended" : statusText)
                    )
                    .accessibilityHint("Shows current sunlight intensity and recommended session time.")
                    
                    // Status text with glassmorphism
                    Text(statusText)
                        .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 15, weight: .regular, design: .rounded))
                        .foregroundColor(isNight ? Color.white.opacity(0.6) : .primary.opacity(0.7))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.05))
                                .background(Blur(style: .systemUltraThinMaterial))
                                .clipShape(Capsule())
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: statusText)

                    // Optional moon accent
                    if isNight {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 18))
                            .foregroundColor(Color.white.opacity(0.15))
                            .padding(.top, 6)
                    }

                    let hour = exposure.isDebugMode ? (exposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
                    if hour >= 12 && hour < 17 {
                        HStack(spacing: 12) {
                            Image(systemName: "sun.max.trianglebadge.exclamationmark.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.orange)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("High UV Alert")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.orange)
                                Text("Avoid taking sun sessions after 12 PM as the UV is high.")
                                    .font(.system(size: 13))
                                    .foregroundColor(.orange.opacity(0.8))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.orange.opacity(0.1))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                        )
                        .padding(.horizontal, 24)
                    } else if let notice = exposure.safetyNotice {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.shield.fill")
                                .foregroundColor(.orange)
                            Text(notice)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.orange.opacity(0.9))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.orange.opacity(0.1))
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    // 🌿 Visual Rhythm (Replaces text)
                    if exposure.canStartSession {
                        SunReadyWaveView()
                            .frame(height: 80)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 28)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                    
                    // Fitzpatrick Skin Type Selector
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Personalized Synthesis")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.orange.opacity(0.8))
                            .textCase(.uppercase)
                            .padding(.horizontal, 28)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(1...6, id: \.self) { type in
                                    SkinTypeButton(type: type, isSelected: exposure.skinType == type) {
                                        exposure.skinType = type
                                        Haptics.selection()
                                    }
                                }
                            }
                            .padding(.horizontal, 28)
                        }
                    }
                    .padding(.vertical, 10)
                    
                    // Start Session
                    Button {
                        if exposure.canStartSession && !isNight && !exposure.didCompleteToday {

                            // 🎧 Start ambient audio (must happen on user tap)
                            AmbientAudioManager.shared.start()

                            withAnimation {
                                showSunscreen = true
                            }
                            
                            Haptics.success()

                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                                withAnimation {
                                    showSunscreen = false
                                    exposure.lockCurrentSession()
                                }
                                
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    camera.stop()
                                }

                                showLockedConfirmation = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                    showLockedConfirmation = false
                                    showTimer = true
                                }
                            }
                        }
                    } label: {
                        Text(exposure.didCompleteToday ? "Session complete" : (isNight ? "The sun is resting" : "Begin this moment"))
                            .accessibilityHint(exposure.didCompleteToday ? "You have finished for today" : (isNight ? "Cannot start session at night" : "Start a short sunlight session"))
                            .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 18 : 17, weight: .semibold))
                            .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 450 : .infinity)
                            .frame(height: UIDevice.current.userInterfaceIdiom == .pad ? 64 : 56)
                            .background(
                                Capsule()
                                    .fill(
                                        exposure.didCompleteToday
                                        ? LinearGradient(colors: [Color.green.opacity(0.3), Color.black.opacity(0.1)], startPoint: .top, endPoint: .bottom)
                                        : (
                                            isNight
                                            ? LinearGradient(
                                                colors: [Color.white.opacity(0.08), Color.white.opacity(0.05)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            : LinearGradient(
                                                colors: [
                                                    Color(red: 1.00, green: 0.68, blue: 0.30),
                                                    Color(red: 1.00, green: 0.78, blue: 0.45)
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    )
                                    .overlay(
                                        Capsule()
                                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                                    )
                            )
                            .foregroundColor(isNight || exposure.didCompleteToday ? .white.opacity(0.6) : .white)
                            .opacity(exposure.canStartSession || isNight || exposure.didCompleteToday ? 1 : 0.4)
                            .animation(.easeInOut(duration: 0.3).delay(0.3), value: exposure.canStartSession || isNight || exposure.didCompleteToday)
                    }
                    .disabled((!exposure.canStartSession && !exposure.didCompleteToday) || isNight || exposure.didCompleteToday)
                    .padding(.horizontal, 28)
                    .padding(.vertical, UIDevice.current.userInterfaceIdiom == .pad ? 20 : 0)
                    
                    if showLockedConfirmation {
                        Text("This moment is yours.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                            .transition(.opacity)
                    }
                    
                    VStack(spacing: 8) {
                        
                        if isLocked {
                            Button {
                                exposure.reset()
                                camera.stop()
                                camera.start()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.clockwise")
                                    Text("Re-measure sunlight")
                                }
                                .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundColor(.secondary)
                            .transition(.opacity)
                        }
                        
                        Text("Estimated from natural light")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 30)
                }
            }
            
            if showSunscreen {
                SunscreenAnimationOverlay()
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .onAppear {
            exposure.reset()
            camera.start()

            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                // Allow camera to run minimum time before any lock
            }
        }
        .onDisappear {
            camera.stop()
            AmbientAudioManager.shared.stop()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                // When returning to the app, reset the sensing state to ensure 
                // they have a fresh measurement.
                exposure.reset()
                camera.start()
            } else if newPhase == .background {
                camera.stop()
                AmbientAudioManager.shared.stop()
            }
        }
        .onReceive(camera.objectWillChange) { _ in
            exposure.update(from: camera)
        }
        .sheet(isPresented: $showTimer) {
            SunSessionTimerView(minutes: exposure.lockedMinutes ?? 5)
                .presentationBackground {
                    Color(red: 0.98, green: 0.82, blue: 0.55)
                }
        }
        .sheet(isPresented: $showNotifications) {
            NotificationInboxView()
        }
        .preferredColorScheme(.light)
    }
}

struct SunscreenAnimationOverlay: View {
    @State private var appear = false
    @State private var breathe = false
    @State private var shimmer = false

    var body: some View {
        ZStack {

            // 🌤️ Soft warm veil (no flash)
            LinearGradient(
                colors: [
                    Color.orange.opacity(0.22),
                    Color.yellow.opacity(0.12),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .opacity(appear ? 1 : 0)

            // ☀️ Breathing sun aura
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.orange.opacity(0.35),
                            Color.orange.opacity(0.15),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 30,
                        endRadius: 240
                    )
                )
                .frame(
                    width: breathe ? 360 : 300,
                    height: breathe ? 360 : 300
                )
                .blur(radius: 40)
                .opacity(appear ? 1 : 0)
                .animation(
                    .easeInOut(duration: 5).repeatForever(autoreverses: true),
                    value: breathe
                )

            // 🧴 Ritual card
            VStack(spacing: 20) {

                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.2))
                        .frame(width: 96, height: 96)
                        .blur(radius: 16)

                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.orange.gradient)
                        .scaleEffect(shimmer ? 1.04 : 0.96)
                        .animation(
                            .easeInOut(duration: 2.8).repeatForever(autoreverses: true),
                            value: shimmer
                        )
                }

                Text("A gentle preparation")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))

                Text("A light layer of sunscreen can help this moment stay comfortable and kind to your skin.")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
            }
            .padding(32)
            .background(
                Blur(style: .systemUltraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 30)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .opacity(appear ? 1 : 0)
            .scaleEffect(appear ? 1 : 0.94)
            .animation(
                .spring(response: 0.7, dampingFraction: 0.85),
                value: appear
            )
        }
        .onAppear {
            appear = true
            breathe = true
            shimmer = true
        }
    }
}

// MARK: - Notification Inbox
struct NotificationInboxView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var manager = NotificationManager.shared

    var body: some View {
        NavigationStack {
            ZStack {
                TimeAwareBackground()
                
                content
            }
            .navigationTitle("Reflections")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !manager.messages.isEmpty {
                        Button("Clear") {
                            manager.clearHistory()
                            Haptics.warning()
                        }
                        .foregroundColor(.red.opacity(0.8))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                }
            }
        }
        // Let system decide color scheme automatically
    }

    @ViewBuilder
    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                if manager.messages.isEmpty {
                    emptyState
                } else {
                    messageList
                }
            }
            .padding(20)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "bell.slash")
                .font(.system(size: 40))
                .foregroundColor(.white.opacity(0.3))
            Text("No reflections yet")
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
            
            Text("No reflections yet")
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
        }
        .padding(.top, 100)
    }

    private var messageList: some View {
        ForEach(manager.messages) { message in
            NotificationItemView(message: message)
        }
    }
}

private struct NotificationItemView: View {
    let message: SolaceNotification

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(message.title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Spacer()
                Text(message.date, style: .time)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.4))
            }
            
            Text(message.body)
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.65))
                .lineLimit(3)
        }
        .padding(20)
        .background(
            Blur(style: .systemUltraThinMaterialDark)
                .clipShape(RoundedRectangle(cornerRadius: 24))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
    }
}

#Preview {
    NavigationStack {
        SunSessionView(
            onSessionComplete: {}
        )
        .environmentObject(SunExposureManager())
    }
}

// MARK: - Star Field for Night
struct StarFieldView: View {
    @State private var twinkle = false

    var body: some View {
        Canvas { context, size in
            let stars = 60
            for i in 0..<stars {
                let x = CGFloat(i * 37 % Int(size.width))
                let y = CGFloat(i * 53 % Int(size.height))
                let radius = CGFloat((i % 3) + 1)
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                    with: .color(.white.opacity(0.45))
                )
            }
        }
        .opacity(twinkle ? 0.5 : 0.3)
        .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: twinkle)
        .onAppear { twinkle = true }
        .ignoresSafeArea()
    }
}

// MARK: - Components

struct SkinTypeButton: View {
    let type: Int
    let isSelected: Bool
    let action: () -> Void
    
    // Skin tones based on Fitzpatrick scale
    private var skinColor: Color {
        switch type {
        case 1: return Color(red: 1.0, green: 0.94, blue: 0.9)
        case 2: return Color(red: 1.0, green: 0.88, blue: 0.75)
        case 3: return Color(red: 0.9, green: 0.75, blue: 0.55)
        case 4: return Color(red: 0.75, green: 0.55, blue: 0.25)
        case 5: return Color(red: 0.5, green: 0.35, blue: 0.2)
        case 6: return Color(red: 0.25, green: 0.15, blue: 0.1)
        default: return .white
        }
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(skinColor)
                        .frame(width: 44, height: 44)
                        .shadow(color: .black.opacity(0.1), radius: 4)
                    
                    if isSelected {
                        Circle()
                            .stroke(Color.orange, lineWidth: 2)
                            .frame(width: 50, height: 50)
                    }
                }
                
                Text("\(type)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(isSelected ? .orange : .secondary)
            }
        }
        .buttonStyle(.plain)
    }
}
