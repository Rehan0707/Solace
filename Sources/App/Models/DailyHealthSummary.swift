
import Foundation

enum DailyLightMood: String, Codable {
    case calm
    case balanced
    case intense
}

struct DailyHealthSummary: Identifiable, Codable {

    // MARK: - Identity
    let id: UUID

    // MARK: - Date
    let date: Date

    // MARK: - Sunlight
    let totalSunlightMinutes: Int
    let sunlightSessions: Int

    // MARK: - Sun Quality
    let vitaminDProgress: Double        // 0.0 – 1.0 (non-medical)
    let lightMood: DailyLightMood
    let sunscreenSuggested: Bool

    // MARK: - Hydration
    var hydrationGlasses: Int

    // MARK: - Sleep
    let sleepHours: Double
    let sleepQuality: SleepQuality

    // MARK: - Initialization
    init(
        date: Date = Date(),
        totalSunlightMinutes: Int,
        sunlightSessions: Int,
        hydrationGlasses: Int,
        sleepHours: Double,
        vitaminDProgress: Double = 0.0,
        lightMood: DailyLightMood = .calm,
        sunscreenSuggested: Bool = false
    ) {
        self.id = UUID()
        self.date = date
        self.totalSunlightMinutes = totalSunlightMinutes
        self.sunlightSessions = sunlightSessions
        self.hydrationGlasses = hydrationGlasses
        self.sleepHours = sleepHours
        self.vitaminDProgress = min(max(vitaminDProgress, 0), 1)
        self.lightMood = lightMood
        self.sunscreenSuggested = sunscreenSuggested
        self.sleepQuality = DailyHealthSummary.calculateSleepQuality(
            sunlightMinutes: totalSunlightMinutes,
            sleepHours: sleepHours
        )
    }
}

// MARK: - Sleep Quality
enum SleepQuality: String, Codable {
    case poor
    case fair
    case good
    case excellent
}

// MARK: - Helpers
extension DailyHealthSummary {

    static func calculateSleepQuality(
        sunlightMinutes: Int,
        sleepHours: Double
    ) -> SleepQuality {

        if sunlightMinutes >= 10 && sleepHours >= 7 {
            return .excellent
        }

        if sunlightMinutes >= 8 && sleepHours >= 6.5 {
            return .good
        }

        if sunlightMinutes >= 5 {
            return .fair
        }

        return .poor
    }
}
