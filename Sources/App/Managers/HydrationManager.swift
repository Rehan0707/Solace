
import Foundation
import Combine

final class HydrationManager: ObservableObject {


    @Published var mlConsumed: Int = 0
    @Published var dailyGoalMl: Int = 2000
    @Published var sipSizeMl: Int = 250
    
    @Published var statusMessage: String = "Stay hydrated"
    @Published var streakCount: Int = 0
    @Published var dailySummary: DailyHealthSummary?

    // MARK: - Legacy / Derived (for UI compatibility)
    var glassesConsumed: Int {
        mlConsumed / max(1, sipSizeMl)
    }
    
    var dailyGoal: Int {
        dailyGoalMl / max(1, sipSizeMl)
    }


    private let calendar = Calendar.current
    private let mlKey = "hydration_ml_consumed"
    private let goalMlKey = "hydration_daily_goal_ml"
    private let sipSizeKey = "hydration_sip_size_ml"
    private let dateKey = "hydration_last_updated_date"
    private let streakKey = "hydration_streak_count"
    private let lastCompletionKey = "hydration_last_completion_date"

    init() {
        loadData()
        setupNotificationObserver()
    }


    static func incrementInUserDefaults() {
        let mlKey = "hydration_ml_consumed"
        let sipSizeKey = "hydration_sip_size_ml"
        let dateKey = "hydration_last_updated_date"
        let now = Date()
        let lastDate = UserDefaults.standard.object(forKey: dateKey) as? Date ?? now
        
        var currentMl = 0
        if Calendar.current.isDate(now, inSameDayAs: lastDate) {
            currentMl = UserDefaults.standard.integer(forKey: mlKey)
        }
        
        let sipSize = UserDefaults.standard.integer(forKey: sipSizeKey)
        let actualSip = sipSize == 0 ? 250 : sipSize
        
        UserDefaults.standard.set(currentMl + actualSip, forKey: mlKey)
        UserDefaults.standard.set(now, forKey: dateKey)
        
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: Notification.Name("HydrationUpdatedExternally"), object: nil)
        }
    }


    func updateGoal(ml: Int) {
        dailyGoalMl = max(500, min(ml, 5000))
        UserDefaults.standard.set(dailyGoalMl, forKey: goalMlKey)
        updateStatus()
        scheduleNextNudgeIfNeeded()
    }
    
    func updateSipSize(ml: Int) {
        sipSizeMl = max(50, min(ml, 1000))
        UserDefaults.standard.set(sipSizeMl, forKey: sipSizeKey)
        updateStatus()
    }

    func addGlass() {
        resetIfNeeded()
        mlConsumed += sipSizeMl
        saveData()
        updateStatus()
        HealthKitManager.shared.logWater(milliliters: sipSizeMl)
        
        if mlConsumed >= dailyGoalMl {
            handleGoalCompletion()
            NotificationCenter.default.post(name: .init("HydrationGoalReached"), object: nil)
            NotificationManager.shared.cancel(id: "solace.hydration.hourly_nudge")
        } else {
            scheduleNextNudgeIfNeeded()
        }
    }

    func removeGlass() {
        resetIfNeeded()
        mlConsumed = max(0, mlConsumed - sipSizeMl)
        saveData()
        updateStatus()
    }

    func resetDay() {
        mlConsumed = 0
        saveData()
        updateStatus()
    }

    private func handleGoalCompletion() {
        let now = Date()
        let lastCompletion = UserDefaults.standard.object(forKey: lastCompletionKey) as? Date
        
        // If already completed today, do nothing
        if let last = lastCompletion, calendar.isDate(now, inSameDayAs: last) {
            return
        }
        
        // Check if it's consecutive (was completed yesterday)
        if let last = lastCompletion {
            if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
               calendar.isDate(last, inSameDayAs: yesterday) {
                streakCount += 1
            } else {
                streakCount = 1
            }
        } else {
            // First time ever completing
            streakCount = 1
        }
        
        UserDefaults.standard.set(now, forKey: lastCompletionKey)
        UserDefaults.standard.set(streakCount, forKey: streakKey)
        Haptics.success()
    }

    func suggestPostSunHydration() {
        statusMessage = "Hydration helps after sunlight"
        NotificationManager.shared.schedulePostSunHydration()
    }

    private func scheduleNextNudgeIfNeeded() {
        let hour = calendar.component(.hour, from: Date())
        
        // Only nudge during waking hours (e.g., 7 AM to 10 PM)
        guard hour >= 7 && hour < 22 else { return }
        
        if mlConsumed < dailyGoalMl {
            NotificationManager.shared.scheduleNextHydrationNudge(inHours: 1.0)
        }
    }

    // MARK: - Persistence & Reset Logic

    private func resetIfNeeded() {
        let now = Date()
        let lastDate = UserDefaults.standard.object(forKey: dateKey) as? Date ?? now
        
        if !calendar.isDate(now, inSameDayAs: lastDate) {
            mlConsumed = 0
            UserDefaults.standard.set(now, forKey: dateKey)
            saveData()
        }
    }

    private func setupNotificationObserver() {
        NotificationCenter.default.addObserver(
            forName: Notification.Name("HydrationUpdatedExternally"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.loadData()
            self?.scheduleNextNudgeIfNeeded()
        }

        NotificationCenter.default.addObserver(
            forName: Notification.Name("SunSessionCompleted"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.suggestPostSunHydration()
        }
    }

    private func saveData() {
        UserDefaults.standard.set(mlConsumed, forKey: mlKey)
        UserDefaults.standard.set(Date(), forKey: dateKey)
    }

    private func loadData() {
        let now = Date()
        let lastDate = UserDefaults.standard.object(forKey: dateKey) as? Date ?? now
        
        dailyGoalMl = UserDefaults.standard.integer(forKey: goalMlKey)
        if dailyGoalMl == 0 { dailyGoalMl = 2000 } // Default 2L
        
        sipSizeMl = UserDefaults.standard.integer(forKey: sipSizeKey)
        if sipSizeMl == 0 { sipSizeMl = 250 } // Default 250ml
        
        streakCount = UserDefaults.standard.integer(forKey: streakKey)
        
        // Check if the streak is still valid (last completed yesterday or today)
        let lastCompletion = UserDefaults.standard.object(forKey: lastCompletionKey) as? Date
        if let last = lastCompletion {
            // Re-evaluating: last completion must be yesterday or today to keep streak
            let diff = calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: now)).day ?? 0
            if diff > 1 {
                streakCount = 0
                UserDefaults.standard.set(0, forKey: streakKey)
            }
        }
        
        if calendar.isDate(now, inSameDayAs: lastDate) {
            mlConsumed = UserDefaults.standard.integer(forKey: mlKey)
        } else {
            mlConsumed = 0
            UserDefaults.standard.set(now, forKey: dateKey)
        }
        updateStatus()
    }

    // MARK: - Status Messaging

    private func updateStatus() {
        let hour = calendar.component(.hour, from: Date())

        if mlConsumed == 0 {
            statusMessage = hour < 10
                ? "A refreshing start to the day"
                : "Time for your first glass"
        } else if mlConsumed < dailyGoalMl {
            statusMessage = hour < 17
                ? "A gentle sip can help"
                : "A calming sip for the evening"
        } else {
            statusMessage = "Your body feels well supported today"
        }
    }
}
