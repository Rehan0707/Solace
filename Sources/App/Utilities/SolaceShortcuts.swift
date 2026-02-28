import AppIntents
import SwiftUI

struct LogWaterIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a glass of water"
    static var description = IntentDescription("Increments your daily hydration by one glass.")

    func perform() async throws -> some IntentResult {
        
        HydrationManager.incrementInUserDefaults()
        return .result(dialog: "Logged. Stay hydrated! 💧")
    }
}

struct SolaceShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogWaterIntent(),
            phrases: [
                "Log water in \(.applicationName)",
                "I just drank water in \(.applicationName)",
                "Log a glass of water in \(.applicationName)"
            ],
            shortTitle: "Log Water",
            systemImageName: "drop.fill"
        )
    }
}
