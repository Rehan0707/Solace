import Foundation


struct VitaminDEngine {

    enum SunStrength {
        case weak
        case moderate
        case strong
    }

    enum LightMood {
        case calm
        case balanced
        case intense
    }

    struct Recommendation {
        let minMinutes: Int
        let maxMinutes: Int
        let message: String
        let confidence: Double
        let mood: LightMood
        let suggestSunscreen: Bool
        let safetyNote: String?
    }

    /// Main recommendation entry point
    static func recommend(
        sunStrength: SunStrength,
        date: Date = Date()
    ) -> Recommendation {

        let hour = Calendar.current.component(.hour, from: date)

        let isMorning = hour >= 7 && hour < 12
        let isMidday  = hour >= 12 && hour < 15
        let isEvening = hour >= 16 && hour < 18

        let safetyNote: String? = isMidday
            ? "Avoid prolonged sun exposure between 12–3 PM."
            : nil

        switch sunStrength {

        case .weak:
            return Recommendation(
                minMinutes: isMorning ? 12 : 10,
                maxMinutes: isMorning ? 18 : 15,
                message: "The light feels gentle and calm. A slightly longer moment may help you feel present.",
                confidence: 0.6,
                mood: .calm,
                suggestSunscreen: false,
                safetyNote: safetyNote
            )

        case .moderate:
            return Recommendation(
                minMinutes: isMorning ? 6 : 5,
                maxMinutes: isMorning ? 10 : 8,
                message: "This feels like a comfortable balance of sunlight.",
                confidence: 0.8,
                mood: .balanced,
                suggestSunscreen: true,
                safetyNote: safetyNote
            )

        case .strong:
            if isMidday {
                return Recommendation(
                    minMinutes: 2,
                    maxMinutes: 4,
                    message: "The sunlight feels strong right now. A brief moment is enough.",
                    confidence: 0.95,
                    mood: .intense,
                    suggestSunscreen: true,
                    safetyNote: safetyNote
                )
            } else if isEvening {
                return Recommendation(
                    minMinutes: 4,
                    maxMinutes: 6,
                    message: "Bright light with a softer tone. Keep it short and gentle.",
                    confidence: 0.9,
                    mood: .balanced,
                    suggestSunscreen: true,
                    safetyNote: safetyNote
                )
            } else {
                return Recommendation(
                    minMinutes: 3,
                    maxMinutes: 6,
                    message: "Bright, clear sunlight. A short pause works well.",
                    confidence: 0.9,
                    mood: .intense,
                    suggestSunscreen: true,
                    safetyNote: safetyNote
                )
            }
        }
    }
}
