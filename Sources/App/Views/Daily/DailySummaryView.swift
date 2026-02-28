import SwiftUI
import Foundation

struct DailySummaryView: View {
    @State private var animateIn = false
    @EnvironmentObject private var sunExposure: SunExposureManager
    @EnvironmentObject private var hydration: HydrationManager
    // Removed @StateObject motion to prevent full view re-renders on every tilt update
    

    private var greeting: String {
        let hour = sunExposure.isDebugMode ? (sunExposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Quiet evening"
        default: return "Restful night"
        }
    }

    private var primaryColor: Color {
        let hour = sunExposure.isDebugMode ? (sunExposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
        // Morning, Midday, and Early Evening (5 AM - 7 PM) use black text for bright backgrounds
        return (5..<19).contains(hour) ? .black : .white
    }

    private var secondaryColor: Color {
        primaryColor.opacity(0.6)
    }

    private var cardStrokeColor: Color {
        primaryColor.opacity(0.15)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TimeAwareBackground()
                    .ignoresSafeArea()
                
                let hour = sunExposure.isDebugMode ? (sunExposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
                let isNight = hour >= 20 || hour <= 5 // Adjusted to match new primaryColor logic
                
                if isNight {
                    StarField()
                        .ignoresSafeArea()
                } else {
                    ParallaxAmbientParticles()
                        .ignoresSafeArea()
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 36) {
                        safetyNotice

                        streakOverview

                        moodHistorySection

                        detailedStatsSection
                        
                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    headerSection
                        .padding(.horizontal, 24)
                        .padding(.top, -14) // Reclaiming space upside
                        .padding(.bottom, 8)
                        .background(
                            Rectangle()
                                .fill(.ultraThinMaterial)
                                .ignoresSafeArea(edges: .top)
                        )
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                animateIn = true
            }
        }
    }
    


    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(secondaryColor)
                        .textCase(.uppercase)
                        .kerning(1.2)
                    
                    Text("Daily Rhythm")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(primaryColor)
                }
                
                Spacer()
                
                NavigationLink {
                    SunstreakView()
                } label: {
                    ZStack {
                        Circle()
                            .fill(primaryColor.opacity(0.1))
                            .frame(width: 44, height: 44)
                        Image(systemName: "calendar")
                            .font(.system(size: 18))
                            .foregroundColor(secondaryColor)
                    }
                }
                .buttonStyle(.plain)
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 1.0)
                        .onEnded { _ in
                            sunExposure.isDebugMode.toggle()
                            if sunExposure.isDebugMode {
                                sunExposure.mockHour = 9
                                Haptics.success()
                            } else {
                                sunExposure.mockHour = nil
                                Haptics.selection()
                            }
                        }
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 0) // Moved up (upside)
        .opacity(animateIn ? 1 : 0)
        .blur(radius: animateIn ? 0 : 8)
        .offset(y: animateIn ? 0 : -20)
    }

    @ViewBuilder
    private var safetyNotice: some View {
        if let notice = sunExposure.safetyNotice {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: "sun.min.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.orange)
                }
                
                Text(notice)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(primaryColor.opacity(0.85))
                    .lineLimit(2)
            }
            .padding(.all, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(cardStrokeColor, lineWidth: 1)
                    )
            )
            .transition(.asymmetric(insertion: .push(from: .top).combined(with: .opacity), removal: .opacity))
        }
    }

    private var streakOverview: some View {
        VStack(spacing: 12) {
            NavigationLink {
                SunstreakView()
            } label: {
                ParallaxStreakCard(
                    title: "Sunlight Streak",
                    count: sunExposure.streakCount,
                    icon: "flame.fill",
                    color: .orange
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Sunlight Streak: \(sunExposure.streakCount) days")
            .accessibilityHint("Tap to view your sunlight history.")
            
            if hydration.streakCount > 0 {
                NavigationLink {
                    HydrationView()
                } label: {
                    ParallaxStreakCard(
                        title: "Hydration Streak",
                        count: hydration.streakCount,
                        icon: "drop.fill",
                        color: .blue
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .opacity(animateIn ? 1 : 0)
        .scaleEffect(animateIn ? 1 : 0.95)
        .offset(y: animateIn ? 0 : 20)
        .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1), value: animateIn)
    }

    private var moodHistorySection: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Light Exposure")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(primaryColor)
                    Text("A reflection of your natural exposure")
                        .font(.system(size: 13))
                        .foregroundColor(secondaryColor)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 18))
                    .foregroundColor(.yellow)
            }
            
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(index == 0 ? recentMoodColor.opacity(0.2) : primaryColor.opacity(0.05))
                                .frame(width: 38, height: 38)
                            
                            Circle()
                                .fill(index == 0 ? recentMoodColor : primaryColor.opacity(0.1))
                                .frame(width: 12, height: 12)
                                .shadow(color: index == 0 ? recentMoodColor.opacity(0.6) : .clear, radius: 6)
                        }
                        
                        Text(["M", "T", "W", "T", "F", "S", "S"][index])
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(index == 0 ? primaryColor.opacity(0.9) : secondaryColor.opacity(0.5))
                    }
                    if index < 6 {
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 30)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(cardStrokeColor, lineWidth: 1.5)
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Light exposure history for the week")
        .accessibilityValue("Today's status is tracking.")
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 20)
        .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.2), value: animateIn)
    }

    private var detailedStatsSection: some View {
        Group {
            if UIDevice.current.userInterfaceIdiom == .pad {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)], spacing: 20) {
                    sunlightSummaryCard
                    hydrationSummaryCard
                    sleepSummaryCard
                }
            } else {
                VStack(spacing: 18) {
                    sunlightSummaryCard
                    hydrationSummaryCard
                    sleepSummaryCard
                }
            }
        }
    }

    private var sunlightSummaryCard: some View {
        NavigationLink {
            SunSessionView(onSessionComplete: {})
        } label: {
            summaryCard(
                title: "Sunlight",
                value: {
                    let hour = sunExposure.isDebugMode ? (sunExposure.mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
                    if sunExposure.didCompleteToday { return "Mindful" }
                    if (7..<12).contains(hour) { return "Optimal" }
                    return sunExposure.suggestedMinutes > 0 ? "\(sunExposure.suggestedMinutes)m" : "Pending"
                }(),
                subtitle: sunlightSubtitle,
                icon: "sun.max.fill",
                accent: .orange,
                progress: sunExposure.vitaminDProgress
            )
        }
        .buttonStyle(.plain)
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 20)
        .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.3), value: animateIn)
    }

    private var hydrationSummaryCard: some View {
        NavigationLink {
            HydrationView()
        } label: {
            ParallaxHydrationCard(
                hydration: hydration,
                primaryColor: primaryColor,
                secondaryColor: secondaryColor,
                accentColor: .blue
            )
        }
        .buttonStyle(.plain)
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 20)
        .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.4), value: animateIn)
    }

    private var sleepSummaryCard: some View {
        NavigationLink {
            SleepInsightView()
        } label: {
            summaryCard(
                title: "Sleep",
                value: {
                    let hour = Calendar.current.component(.hour, from: Date())
                    if (21...23).contains(hour) || (0...4).contains(hour) { return "Rest" }
                    return "Wind Down"
                }(),
                subtitle: {
                    let hour = Calendar.current.component(.hour, from: Date())
                    if hour >= 18 || hour < 5 { return "Prepare for deep rest" }
                    return "Prioritize light today"
                }(),
                icon: "moon.stars.fill",
                accent: .indigo,
                progress: 0.0
            )
        }
        .buttonStyle(.plain)
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 20)
        .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.5), value: animateIn)
    }
    
    // MARK: - Helpers
    
    private var sunlightSubtitle: String {
        if sunExposure.suggestedMinutes == 0 { return "Open sky works best" }
        if sunExposure.vitaminDProgress >= 1 { return "Goal reached" }
        switch sunExposure.lightMood {
        case .calm: return "Soft, morning light"
        case .balanced: return "Balanced exposure"
        case .intense: return "Bright midday sun"
        }
    }

    @State private var hoveredCard: String? = nil

    private func summaryCard(
        title: String,
        value: String,
        subtitle: String,
        icon: String,
        accent: Color,
        progress: Double
    ) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(primaryColor.opacity(0.03))
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: .black.opacity(hoveredCard == title ? 0.2 : 0.12), radius: 20, x: 0, y: 15)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [primaryColor.opacity(0.2), primaryColor.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    // Modern Icon Container
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.12))
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(accent.gradient)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(primaryColor)
                        
                        Text(value)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(primaryColor)
                        
                        Text(subtitle)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(secondaryColor)
                            .lineLimit(1)
                    }

                    Spacer()

                    if progress > 0 {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(accent.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)

                Spacer()

                // High-End Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(primaryColor.opacity(0.08))
                            .frame(height: 5)
                        
                        if progress > 0 {
                            Capsule()
                                .fill(accent.gradient)
                                .frame(width: geo.size.width * CGFloat(min(progress, 1.0)), height: 5)
                                .shadow(color: accent.opacity(0.3), radius: 6, x: 0, y: 3)
                        }
                    }
                }
                .frame(height: 5)
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
            }
        }
        .frame(minHeight: 145)
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.selection()
        }
        .scaleEffect(hoveredCard == title ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: hoveredCard)
        .onHover { isHovering in
            hoveredCard = isHovering ? title : nil
        }
    }

    private var recentMoodColor: Color {
        let hour = Calendar.current.component(.hour, from: Date())
        if (7..<12).contains(hour) { return Color.orange }
        if (12..<17).contains(hour) { return Color.yellow }
        return Color.indigo.opacity(0.8)
    }
}

// MARK: - Localized Motion Components to Prevent Hangs

/// Isolated parallax background to prevent DailySummaryView re-renders
private struct ParallaxAmbientParticles: View {
    @StateObject private var motion = MotionManager()
    var body: some View {
        AmbientParticles(tilt: motion.roll)
    }
}

/// Isolated parallax card to prevent DailySummaryView re-renders
private struct ParallaxStreakCard: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color
    @StateObject private var motion = MotionManager()
    
    var body: some View {
        DailySummaryView.StreakCardInternal(title: title, count: count, icon: icon, color: color)
            .rotation3DEffect(.degrees(motion.roll * 6), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(motion.pitch * 4), axis: (x: 1, y: 0, z: 0))
    }
}

/// Isolated parallax hydration card with liquid effect
private struct ParallaxHydrationCard: View {
    let hydration: HydrationManager
    let primaryColor: Color
    let secondaryColor: Color
    let accentColor: Color // Added accent color
    @StateObject private var motion = MotionManager()
    @State private var isHovered = false
    
    var body: some View {
        let progress = CGFloat(hydration.mlConsumed) / CGFloat(max(hydration.dailyGoalMl, 1))
        
        ZStack {
            // MARK: - Liquid Glass Card
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(accentColor.opacity(0.12)) // Increased opacity slightly for contrast
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: accentColor.opacity(isHovered ? 0.3 : 0.2), radius: 20, x: 0, y: 12)
                .overlay(
                    ZStack {
                        // Water Wave Background
                        WaterWaveView(progress: progress, color: accentColor, tilt: motion.roll)
                            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                            .opacity(0.55) // Slightly softer wave
                        
                        // Glass Overlay/Border
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [.white.opacity(0.6), .white.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    }
                )

            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    // Modern Icon Container
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.25))
                            .frame(width: 44, height: 44)
                            .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                        
                        Image(systemName: "drop.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(radius: 2)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hydration")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundColor(primaryColor)
                            .shadow(color: primaryColor == .white ? .black.opacity(0.2) : .clear, radius: 2, x: 0, y: 1)
                        
                        Text("\(hydration.mlConsumed.formatted()) / \(hydration.dailyGoalMl.formatted()) ml")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(primaryColor)
                            .shadow(color: primaryColor == .white ? .black.opacity(0.2) : .clear, radius: 2, x: 0, y: 1)
                        
                        Text(hydration.statusMessage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(secondaryColor)
                            .lineLimit(1)
                            .shadow(color: primaryColor == .white ? .black.opacity(0.2) : .clear, radius: 2, x: 0, y: 1)
                    }

                    Spacer()

                    if progress > 0 {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(accentColor.opacity(0.4))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)

                Spacer()
                
                // Bottom spacing for better visual balance with the wave
                Spacer().frame(height: 22)
            }
        }
        .frame(minHeight: 145)
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.selection()
        }
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .rotation3DEffect(.degrees(motion.roll * 4), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(motion.pitch * 3), axis: (x: 1, y: 0, z: 0))
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
        .onHover { isHovering in
            isHovered = isHovering
        }
    }
}


extension DailySummaryView {
    struct StreakCardInternal: View {
        let title: String
        let count: Int
        let icon: String
        let color: Color
        
        @Environment(\.colorScheme) var colorScheme
        @State private var isHovered = false
        
        var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.primary.opacity(0.03))
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .shadow(color: .black.opacity(isHovered ? 0.15 : 0.06), radius: 20, x: 0, y: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [.primary.opacity(0.2), .primary.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )

                HStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [color, color.opacity(0.8)], center: .center, startRadius: 0, endRadius: 35))
                        Image(systemName: icon)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(color: color.opacity(0.5), radius: 8)
                    }
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(color.gradient.opacity(0.15)))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(.primary.opacity(0.6))
                            .textCase(.uppercase)
                            .kerning(0.5)
                        Text("\(count) Days")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary.opacity(0.3))
                }
                .padding(.horizontal, 24)
            }
            .frame(minHeight: 100)
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
            .onHover { isHovered = $0 }
        }
    }
}

private struct StarField: View {
    @State private var stars: [Star] = (0..<15).map { _ in Star.random() }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(stars) { star in
                    Circle()
                        .fill(Color.white.opacity(0.6))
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
                size: CGFloat.random(in: 1...2.5),
                opacity: Double.random(in: 0.2...0.5),
                pulse: CGFloat.random(in: 0.8...1.1),
                duration: Double.random(in: 4...10),
                delay: Double.random(in: 0...4)
            )
        }
    }
}


private struct AmbientParticles: View {
    let tilt: Double
    @State private var particles: [Particle] = (0..<12).map { _ in Particle.random() }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(particles) { particle in
                    Circle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: particle.size, height: particle.size)
                        .position(x: particle.x * geo.size.width, y: particle.y * geo.size.height)
                        .offset(x: CGFloat(tilt * particle.speed * 15))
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
        var speed: Double

        static func random() -> Particle {
            Particle(
                x: CGFloat.random(in: 0...1),
                y: CGFloat.random(in: 0...1),
                size: CGFloat.random(in: 2...5),
                opacity: Double.random(in: 0.1...0.25),
                duration: Double.random(in: 8...15),
                delay: Double.random(in: 0...5),
                speed: Double.random(in: 0.5...1.5)
            )
        }
    }
}

#Preview {
    DailySummaryView()
        .environmentObject(SunExposureManager())
        .environmentObject(HydrationManager())
}

