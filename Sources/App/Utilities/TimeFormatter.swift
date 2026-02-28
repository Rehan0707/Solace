
import Foundation

enum TimeFormatter {

    /// Formats seconds into mm:ss (used for timers)
    static func minutesAndSeconds(from seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }

    /// Formats minutes into a readable string (e.g., "15 min")
    static func minutes(_ value: Int) -> String {
        "\(value) min"
    }

    /// Formats duration into hours and minutes (e.g., "7h 20m")
    static func hoursAndMinutes(from hours: Double) -> String {
        let totalMinutes = Int(hours * 60)
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        return "\(h)h \(m)m"
    }

    /// Returns time-of-day greeting based on current hour
    static func timeOfDayGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())

        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        case 17..<22:
            return "Good Evening"
        default:
            return "Good Night"
        }
    }
}
