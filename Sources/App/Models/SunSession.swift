
import Foundation

enum SessionPeriod: String, Codable {
    case morning
    case afternoon
    case evening
}

struct SunSession: Identifiable, Codable {

    // MARK: - Identity
    let id: UUID

    // MARK: - Session Timing
    let startTime: Date
    let endTime: Date
    let durationMinutes: Int

    /// Human‑readable duration for UI (no additional logic)
    var durationText: String {
        "\(durationMinutes) min"
    }

    // MARK: - Context (Non-medical)
    let sessionPeriod: SessionPeriod

    // MARK: - Initialization
    init(
        startTime: Date,
        endTime: Date
    ) {
        self.id = UUID()
        self.startTime = startTime
        self.endTime = endTime
        self.durationMinutes = max(0, Int((endTime.timeIntervalSince(startTime) / 60).rounded()))

        let hour = Calendar.current.component(.hour, from: startTime)

        if (7...10).contains(hour) {
            self.sessionPeriod = .morning
        } else if (11...16).contains(hour) {
            self.sessionPeriod = .afternoon
        } else {
            self.sessionPeriod = .evening
        }
    }
}
