
import Foundation
import UserNotifications
import Combine

struct SolaceNotification: Identifiable, Codable {
    let id: String
    let title: String
    let body: String
    let date: Date
}

final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {

    static let shared = NotificationManager()
    
    @Published var messages: [SolaceNotification] = []
    private let historyKey = "solace.notifications.history"

    private override init() {
        super.init()
        loadHistory()
        UNUserNotificationCenter.current().delegate = self
        setupCategories()
    }

    private func setupCategories() {
        let logAction = UNNotificationAction(
            identifier: "solace.action.log_hydration",
            title: "I've had a glass 💧",
            options: .authenticationRequired
        )

        let remindAction = UNNotificationAction(
            identifier: "solace.action.remind_later",
            title: "Remind me later ⏳",
            options: []
        )

        let hydrationCategory = UNNotificationCategory(
            identifier: "solace.category.hydration",
            actions: [logAction, remindAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        UNUserNotificationCenter.current().setNotificationCategories([hydrationCategory])
    }

    // MARK: - Delegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let content = notification.request.content
        saveNotification(id: notification.request.identifier, title: content.title, body: content.body)
        
        // Show banner, sound and list even when app is in foreground
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let content = response.notification.request.content
        saveNotification(id: response.notification.request.identifier, title: content.title, body: content.body)
        
        let identifier = response.actionIdentifier
        
        if identifier == "solace.action.log_hydration" {
            HydrationManager.incrementInUserDefaults()
        } else if identifier == "solace.action.remind_later" {
            // Snooze for 30 minutes
            let content = response.notification.request.content.mutableCopy() as! UNMutableNotificationContent
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1800, repeats: false)
            let request = UNNotificationRequest(
                identifier: response.notification.request.identifier + ".snooze",
                content: content,
                trigger: trigger
            )
            UNUserNotificationCenter.current().add(request)
        }
        
        completionHandler()
    }
    
    private func saveNotification(id: String, title: String, body: String) {
        // Prevent duplicates in history
        if messages.contains(where: { $0.id == id }) { return }
        
        let newNotif = SolaceNotification(id: id, title: title, body: body, date: Date())
        DispatchQueue.main.async {
            // Keep last 10
            self.messages.insert(newNotif, at: 0)
            if self.messages.count > 10 { self.messages.removeLast() }
            self.persistHistory()
        }
    }
    
    private func persistHistory() {
        if let data = try? JSONEncoder().encode(messages) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }
    
    private func loadHistory() {
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let logs = try? JSONDecoder().decode([SolaceNotification].self, from: data) {
            self.messages = logs
        }
    }

    // MARK: - Permissions

    func requestPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("DEBUG: Notification permission error:", error)
            }
            print("DEBUG: Notifications granted: \(granted)")
            
            if !granted {
                print("DEBUG: User denied notifications. Please enable them in System Settings.")
            }
        }
    }

    // MARK: - Gentle Morning Sun Reminder

    func scheduleMorningSunReminder() {
        // 8:00 AM - The initial invitation
        scheduleCalendarNotification(
            id: "solace.sun.morning",
            title: "Rise and shine 🌅",
            body: "The sun is beginning its journey. Step outside for a moment to sync your natural clock. ✨",
            hour: 8, minute: 0
        )
        
        // 10:30 AM - The 'don't miss the soft light' nudge
        scheduleCalendarNotification(
            id: "solace.sun.morning_late",
            title: "The morning light is soft ☀️",
            body: "Before the midday heat settles in, take 10 minutes to breathe in the natural light. Your mood will thank you. 🌿",
            hour: 10, minute: 30
        )
    }

    // MARK: - Evening Wind‑Down Reminder 🌙

    func scheduleEveningWindDownReminder() {
        // 6:30 PM - Golden Hour Reflection
        scheduleCalendarNotification(
            id: "solace.sun.golden_hour",
            title: "The Golden Hour 🍯",
            body: "The day is softening. Take a final moment of warm, low-angle light before the stars arrive. ✨",
            hour: 18, minute: 30
        )
        
        // 9:00 PM - Initial Wind Down
        scheduleCalendarNotification(
            id: "solace.winddown.early",
            title: "Softening the focus 🕯️",
            body: "Time to trade the blue light for amber. Dim your screens and let your mind prepare for rest. 🌙",
            hour: 21, minute: 0
        )
        
        // 10:30 PM - Sleep Integration
        scheduleCalendarNotification(
            id: "solace.winddown.late",
            title: "The moon is high 🌌",
            body: "Rest is a gift you give yourself. The world is quiet now—it's time for you to be too. Sweet dreams. ✨",
            hour: 22, minute: 30
        )
    }

    // MARK: - Sun Session Reminder

    func scheduleSunReminder(
        title: String = "Sun's out, fun's out ☀️",
        body: String = "Don't let the plants have all the fun. Go photosynthesize for a bit! 🌿",
        afterMinutes minutes: Int
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(max(minutes, 1) * 60),
            repeats: false
        )

        let id = "solace.sun.reminder"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        // Removed premature saveNotification
        hasPending(id) { exists in
            if !exists {
                UNUserNotificationCenter.current().add(request)
            }
        }
    }

    func schedulePostSunHydration() {
        let content = UNMutableNotificationContent()
        content.title = "Refill your light 💧"
        content.body = "Sunlight is beautiful, but it can be thirsty work. A glass of water now will help you feel balanced. ✨"
        content.sound = .default
        content.categoryIdentifier = "solace.category.hydration"

        // Send in 5 minutes after session
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 300, repeats: false)
        let request = UNNotificationRequest(identifier: "solace.hydration.post_sun", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func scheduleNextHydrationNudge(inHours hours: Double = 1.0) {
        // Cancel any existing nudge to avoid double-up
        cancel(id: "solace.hydration.hourly_nudge")

        let content = UNMutableNotificationContent()
        content.title = "A gentle reminder 💧"
        content.body = "Time for your next glass of water. Keep that natural flow going! ✨"
        content.sound = .default
        content.categoryIdentifier = "solace.category.hydration"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600 * hours, repeats: false)
        let request = UNNotificationRequest(identifier: "solace.hydration.hourly_nudge", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func scheduleTestHydrationNotification() {
        print("DEBUG: Scheduling test notification...")
        let content = UNMutableNotificationContent()
        content.title = "Time for a sip? 💧"
        content.body = "This is a test to see if you can log your water from here. Give it a try! ✨"
        content.sound = .default
        content.categoryIdentifier = "solace.category.hydration"

        // Use a unique ID so multiple test notifications can appear in history
        let testId = "solace.test.hydration.\(Int(Date().timeIntervalSince1970))"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: testId, content: content, trigger: trigger)
        
        saveNotification(id: testId, title: content.title, body: content.body)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("DEBUG: Error scheduling notification: \(error.localizedDescription)")
            } else {
                print("DEBUG: Test notification scheduled for 5 seconds from now")
            }
        }
    }

    // MARK: - Hydration Reminder (Simple)

    func scheduleHydrationReminder(
        title: String = "A small pause 💧",
        body: String = "A sip of water can quietly support how you feel right now. 🌿",
        afterMinutes minutes: Int
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = "solace.category.hydration"

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(max(minutes, 1) * 60),
            repeats: false
        )

        let id = "solace.hydration.reminder"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        
        hasPending(id) { exists in
            if !exists {
                UNUserNotificationCenter.current().add(request)
            }
        }
    }

    // MARK: - Adaptive Goal Reminders 🎯
    // This is the brain of the notification system. It analyzes the user's
    // current progress and shifts reminders to be relevant or silent.

    func checkProgressReminders(
        sunCompleted: Bool,
        mlConsumed: Int,
        dailyGoalMl: Int
    ) {
        let calendar = Calendar.current
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        
        // --- HYDRATION ---
        
        // 1. Midday Check (12:30 PM)
        // If it's before 12:30 PM and they haven't drunk a third of their goal, nudge them at 12:30 PM.
        // If it's past 12:30 PM or they've already drunk enough, cancel any pending nudge.
        if hour < 12 && mlConsumed < (dailyGoalMl / 3) {
            scheduleCalendarNotification(
                id: "solace.progress.midday_water",
                title: "Midday Refresh 💧",
                body: "A glass of water now will keep your energy steady through the afternoon. ✨",
                category: "solace.category.hydration",
                hour: 12, minute: 30,
                repeats: false
            )
        } else {
            cancel(id: "solace.progress.midday_water")
        }

        // 2. Late Day Support (4:30 PM)
        // If they are still below 70% of goal at 4:30 PM
        if hour < 16 && mlConsumed < Int(Double(dailyGoalMl) * 0.7) {
            scheduleCalendarNotification(
                id: "solace.progress.afternoon_water",
                title: "Keeping the flow 💧",
                body: "You're doing great. A few more sips before evening will keep your body supported. 🌿",
                category: "solace.category.hydration",
                hour: 16, minute: 30,
                repeats: false
            )
        } else if mlConsumed >= dailyGoalMl {
            cancel(id: "solace.progress.afternoon_water")
        }

        // --- SUNLIGHT ---

        // 3. Afternoon Sunlight Nudge (3:30 PM)
        // If they haven't seen sun yet and it's before 3:30 PM.
        if !sunCompleted && hour < 15 {
            scheduleCalendarNotification(
                id: "solace.progress.afternoon_sun",
                title: "Catch the afternoon glow 🌤️",
                body: "The light is changing. Take a 5-minute pause outside before the day begins to fade. ✨",
                hour: 15, minute: 30,
                repeats: false
            )
        } else {
            cancel(id: "solace.progress.afternoon_sun")
        }
        
        // 4. Achievement Celebration (7:30 PM)
        // Only if both goals are met.
        if sunCompleted && mlConsumed >= dailyGoalMl {
            if hour < 19 {
                scheduleCalendarNotification(
                    id: "solace.progress.success",
                    title: "Rhythm in harmony ✨",
                    body: "You've met your goals for today. Carry this sense of balance into your evening. 🌙",
                    hour: 19, minute: 30,
                    repeats: false
                )
            }
        } else {
            cancel(id: "solace.progress.success")
        }
    }

    private func scheduleCalendarNotification(
        id: String,
        title: String,
        body: String,
        category: String? = nil,
        hour: Int,
        minute: Int,
        repeats: Bool = true
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        if let category = category {
            content.categoryIdentifier = category
        }

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: repeats)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Utilities

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func clearHistory() {
        DispatchQueue.main.async {
            self.messages = []
            UserDefaults.standard.removeObject(forKey: self.historyKey)
        }
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [id])
    }

    private func hasPending(_ id: String, completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            completion(requests.contains { $0.identifier == id })
        }
    }
}
