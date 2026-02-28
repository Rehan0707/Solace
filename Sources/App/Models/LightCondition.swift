import Foundation

/// Represents coarse, qualitative sunlight conditions inferred from camera input.
/// This is a wellness-oriented signal (not lux, UV, or medical measurement).
enum LightCondition: String, Equatable {
    case low
    case medium
    case high
    case unknown

    var allowsSession: Bool {
        self == .medium || self == .high
    }

    var userMessage: String {
        switch self {
        case .low:
            return "Try stepping into sunlight"
        case .medium:
            return "Indirect sunlight detected"
        case .high:
            return "Direct sunlight detected"
        case .unknown:
            return "Measuring sunlight…"
        }
    }
}
