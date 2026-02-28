import SwiftUI
import Combine
import SwiftData

@main
struct SolaceApp: App {

    @StateObject private var sunManager = SunExposureManager()
    @StateObject private var hydrationManager = HydrationManager()
    @StateObject private var navManager = NavigationManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(sunManager)
                .environmentObject(hydrationManager)
                .environmentObject(navManager)
                .modelContainer(for: DailyMetric.self)
                .ignoresSafeArea()
                .onAppear {
                    syncReminders()
                }
                .onReceive(sunManager.objectWillChange.debounce(for: .seconds(2), scheduler: RunLoop.main)) { _ in
                    syncReminders()
                }
                .onReceive(hydrationManager.objectWillChange.debounce(for: .seconds(2), scheduler: RunLoop.main)) { _ in
                    syncReminders()
                }
        }
    }
    
    private func syncReminders() {
        guard UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") else { return }
        
        // Use a slight delay to ensure the managers have finished their updates
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            NotificationManager.shared.checkProgressReminders(
                sunCompleted: sunManager.didCompleteToday,
                mlConsumed: hydrationManager.mlConsumed,
                dailyGoalMl: hydrationManager.dailyGoalMl
            )
        }
    }
}
