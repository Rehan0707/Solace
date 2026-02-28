import Foundation
import Combine

enum ExposureLightMood {
    case calm
    case balanced
    case intense
}

/// Trust‑first sunlight session engine.
/// Apple‑style: conservative, stable, non‑medical.
final class SunExposureManager: ObservableObject {

    // MARK: - Published UI State
    @Published var suggestedMinutes: Int = 0
    @Published var canStartSession: Bool = false
    @Published var message: String = "Finding natural light…"
    @Published var lockedMinutes: Int? = nil
    @Published var shouldStopCamera: Bool = false

    @Published private(set) var streakCount: Int = 0
    @Published private(set) var didCompleteToday: Bool = false

    @Published var shouldSuggestSunscreen: Bool = false
    @Published var lightMood: ExposureLightMood = .calm
    @Published var vitaminDProgress: Double = 0.0
    @Published var safetyNotice: String? = nil

    // MARK: - Real Logic & Debug
    @Published var skinType: Int = 2 // Fitzpatrick Scale 1-6 (Default 2)
    @Published var isDebugMode: Bool = false
    @Published var mockHour: Int? = nil

    // MARK: - Internal Timing
    private let minimumOutdoorTime: TimeInterval = 3.0

    private var outdoorSince: Date? = nil
    private var lastOutdoorSeenAt: Date? = nil
    private let outdoorGraceWindow: TimeInterval = 2.0

    private let streakKey = "sun_streak_count"
    private let lastCompletionKey = "sun_last_completion_date"

    init() {
        loadStreak()
    }

    // MARK: - Reset
    func reset() {
        suggestedMinutes = 0
        canStartSession = false
        lockedMinutes = nil
        shouldStopCamera = false
        outdoorSince = nil
        lastOutdoorSeenAt = nil

        message = didCompleteToday
            ? "You’ve already welcomed sunlight today"
            : "Finding natural light…"
    }

    func lockCurrentSession() {
        guard lockedMinutes == nil, suggestedMinutes > 0 else { return }

        lockedMinutes = suggestedMinutes
        canStartSession = true
        shouldStopCamera = true
        message = "Session ready"
    }

    // MARK: - Core Update
    func update(from camera: CameraLightAnalyzer) {

        // Locked session → freeze UI
        if let locked = lockedMinutes {
            suggestedMinutes = locked
            canStartSession = true
            shouldStopCamera = true
            return
        }

        // Already completed today
        if didCompleteToday {
            shouldStopCamera = true
            message = "You’ve already welcomed sunlight today"
            return
        }

        let isOutdoorState: Bool
        switch camera.lightState {
        case .outdoor, .window: isOutdoorState = true
        default: isOutdoorState = false
        }

        if isOutdoorState {
            lastOutdoorSeenAt = Date()
        } else {
            if let last = lastOutdoorSeenAt,
               Date().timeIntervalSince(last) <= outdoorGraceWindow {
                // Treat as still outdoor (sensor noise forgiveness)
            } else {
                outdoorSince = nil
                lastOutdoorSeenAt = nil
                suggestedMinutes = 0
                canStartSession = false
                if camera.lightState == .invalid {
                    message = "Camera seems covered or it’s too dark"
                } else if camera.lightState == .indoor || camera.confidence < 0.6 {
                    message = "You’re indoors — step into open sunlight"
                } else {
                    message = "Checking the light around you…"
                }
                return
            }
        }

        if outdoorSince == nil {
            outdoorSince = Date()

            if camera.confidence < 0.85 {
                message = "Natural light detected — hold steady"
                return
            }
        }

        // Require stable natural light (Conservative: 1.5s to 6s depending on quality)
        let elapsed = Date().timeIntervalSince(outdoorSince!)
        let requiredTime: TimeInterval
        
        switch camera.lightState {
        case .outdoor(strength: .strong):    requiredTime = 1.0
        case .outdoor(strength: .moderate):  requiredTime = 2.0
        case .outdoor(strength: .weak):      requiredTime = 4.0
        case .window:              requiredTime = 6.0
        default:                   requiredTime = 3.0
        }
        
        if elapsed < requiredTime {
            return
        }

        // VALID OUTDOOR LIGHT
        let baseMinutes: Int
        
        // Dynamic Minute Calculation
        // Map lightLevel (0.35 -> 1.0) to minutes (30 -> 10)
        // Brighter light (1.0) = less time needed
        // Weaker light (0.35) = more time needed
        
        let intensity = max(0.0, min(camera.lightLevel, 1.0))
        let dynamicMinutes = 30.0 - (intensity * 20.0) // 1.0 -> 10m, 0.0 -> 30m
        
        switch camera.lightState {
        case .window:
            baseMinutes = 25 // Window light is indirect, requires more time
            shouldSuggestSunscreen = false
            lightMood = .calm
            message = "Window light detected — step outside for actual sunlight"

        case .outdoor(strength: let strength):
            switch strength {
            case .strong:
                baseMinutes = Int(dynamicMinutes) // ~10-14m
                shouldSuggestSunscreen = true
                lightMood = .intense

            case .moderate:
                baseMinutes = Int(dynamicMinutes) // ~15-19m
                shouldSuggestSunscreen = true
                lightMood = .balanced

            case .weak:
                baseMinutes = Int(dynamicMinutes) // ~20-30m
                shouldSuggestSunscreen = false
                lightMood = .calm
            }
        default:
            return
        }

        // Gentle adaptive tuning (Apple‑safe, no fake precision)
        var minutes = baseMinutes

        // Confidence adjustment
        if camera.confidence >= 0.9 {
            minutes += 1 // Small nudge for high confidence
        } else if camera.confidence < 0.7 {
            minutes -= 2 // Conservative if unsure
        }

        // Time‑of‑day adjustment - Morning vs Harsh Midday (conservative window: 11am-4pm)
        let hour = isDebugMode ? (mockHour ?? 9) : Calendar.current.component(.hour, from: Date())
        
        // Time‑of‑day adjustment - Morning vs Harsh Midday
        // Globally, UV is typically highest between 11 AM and 4 PM.
        let isPeakWindow = (11...16).contains(hour)
        let isMorning = (7..<11).contains(hour)
        
        if isMorning {
            minutes += 2          // extra time in optimal morning light
        } else if isPeakWindow {
            minutes -= 5          // less time in harsh midday sun (conservative)
        }

        // Clamp to safe, realistic range (1 to 60 minutes)
        minutes = max(1, min(minutes, 60))

        // Fitzpatrick Scale Adjustment (Real Health Logic)
        // Type I-II: Fast vitamin D synthesis, high burn risk.
        // Type V-VI: Slow vitamin D synthesis, low burn risk (needs more time).
        let skinMultiplier: Double
        switch skinType {
        case 1: skinMultiplier = 0.8  // Very fair
        case 2: skinMultiplier = 1.0  // Fair (Baseline)
        case 3: skinMultiplier = 1.3  // Medium
        case 4: skinMultiplier = 1.7  // Olive/Brown
        case 5: skinMultiplier = 2.2  // Dark Brown
        case 6: skinMultiplier = 3.0  // Very Dark/Black
        default: skinMultiplier = 1.0
        }
        
        minutes = Int(Double(minutes) * skinMultiplier)
        minutes = max(1, min(minutes, 60)) // Hard cap at 60m

        if minutes <= 0 {
            suggestedMinutes = 0
            canStartSession = false
            message = "Step into open sunlight"
            return
        }
        
        // Adaptive Safety Notice: Uses Intensity + Time to "manage" different regions
        let isIntense = camera.lightState == .outdoor(strength: .strong) || camera.lightLevel > 0.7
        
        if isIntense && isPeakWindow {
            safetyNotice = "Sunlight is at peak intensity. Shorter sessions are recommended to protect your skin."
        } else if isPeakWindow {
            safetyNotice = "UV levels are typically high during midday. Monitor your exposure carefully."
        } else if isIntense {
            safetyNotice = "The sun is unexpectedly bright. Consider a shorter session."
        } else {
            safetyNotice = nil
        }


        // Always ensure canStartSession is true if we have valid minutes and passed stabilization
        if lockedMinutes == nil {
            // Allow small fluctuations without resetting everything unless the delta is significant (> 2 mins)
            if abs(suggestedMinutes - minutes) > 1 || !canStartSession {
                suggestedMinutes = minutes
                canStartSession = true
                
                // Only override message if we aren't already showing "Window light"
                if camera.lightState != .window {
                    message = "Sunlight confirmed — take your time"
                }
                
                vitaminDProgress = min(Double(minutes) / 25.0, 1.0)
            }
        }
    }

    // MARK: - Completion
    func completeTodaySession() {
        let today = Calendar.current.startOfDay(for: Date())

        if let last = UserDefaults.standard.object(forKey: lastCompletionKey) as? Date,
           Calendar.current.isDate(last, inSameDayAs: today) {
            return
        }

        streakCount += 1
        vitaminDProgress = 1.0
        didCompleteToday = true
        message = "You’re done for today"
        shouldStopCamera = true

        UserDefaults.standard.set(today, forKey: lastCompletionKey)
        UserDefaults.standard.set(streakCount, forKey: streakKey)

        // Cancel the warning alert since they finished it
        NotificationManager.shared.cancel(id: "solace.sun.SunSessionMissed")
    }

    private func loadStreak() {
        streakCount = UserDefaults.standard.integer(forKey: streakKey)

        if let last = UserDefaults.standard.object(forKey: lastCompletionKey) as? Date {
            let today = Calendar.current.startOfDay(for: Date())
            didCompleteToday = Calendar.current.isDate(last, inSameDayAs: today)
        }
    }
}
