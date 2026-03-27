import Foundation
import UserNotifications
import AudioToolbox

class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()
    @Published var isAuthorized = false
    @Published var nextReminderTime: Date?
    @Published var nextReminderTitle: String?

    private let smartReminderID = "adirfitt_smart"
    private let morningReminderID = "adirfitt_morning"

    // Custom sound for all meal reminders
    private let mealSound = UNNotificationSound(named: UNNotificationSoundName("time_to_eat.caf"))

    override init() {
        super.init()
        checkAuthorization()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion(granted)
            }
        }
    }

    func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func loadPendingReminders() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            DispatchQueue.main.async {
                if let smart = requests.first(where: { $0.identifier == self.smartReminderID }),
                   let trigger = smart.trigger as? UNTimeIntervalNotificationTrigger {
                    self.nextReminderTime = trigger.nextTriggerDate()
                    self.nextReminderTitle = smart.content.title
                } else if let morning = requests.first(where: { $0.identifier == self.morningReminderID }),
                          let trigger = morning.trigger as? UNCalendarNotificationTrigger {
                    self.nextReminderTime = trigger.nextTriggerDate()
                    self.nextReminderTitle = morning.content.title
                } else {
                    self.nextReminderTime = nil
                    self.nextReminderTitle = nil
                }
            }
        }
    }

    func sendTestReminder() {
        if !isAuthorized {
            requestPermission { _ in }
        }

        // Vibrate immediately
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)

        let content = UNMutableNotificationContent()
        content.title = "🏋️ AdirFitt"
        content.body = "התזכורות עובדות! תקבל הודעות לפי דפוס האכילה שלך."
        content.sound = mealSound

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: "adirfitt_test", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)

        DispatchQueue.main.async {
            self.nextReminderTime = Date().addingTimeInterval(3)
            self.nextReminderTitle = content.title
        }
    }

    // MARK: - AI Smart Reminder
    func scheduleSmartReminder(store: FoodStore) {
        guard isAuthorized else { return }
        guard store.reminderSettings.isEnabled else { return }
        guard store.remainingCalories > 0 else { return }

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [smartReminderID])

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"

        let todayMeals: [(name: String, calories: Int, protein: Double, time: String)] = store.todayEntries.map { entry in
            (name: entry.name, calories: entry.calories, protein: entry.protein, time: formatter.string(from: entry.date))
        }

        let calorieTarget = store.goals.calorieTarget
        let proteinTarget = store.goals.proteinTarget
        let currentCalories = store.todayCalories
        let currentProtein = store.todayProtein
        let currentHour = Calendar.current.component(.hour, from: Date())

        Task {
            do {
                let reminder = try await AIService.planNextReminder(
                    todayMeals: todayMeals,
                    calorieTarget: calorieTarget,
                    proteinTarget: proteinTarget,
                    currentCalories: currentCalories,
                    currentProtein: currentProtein,
                    currentHour: currentHour,
                    mealsPerDay: store.reminderSettings.mealsPerDay
                )

                guard reminder.shouldRemind, reminder.delayMinutes > 0 else { return }

                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.message
                content.sound = self.mealSound

                let delay = TimeInterval(reminder.delayMinutes * 60)

                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: delay,
                    repeats: false
                )

                let request = UNNotificationRequest(
                    identifier: self.smartReminderID,
                    content: content,
                    trigger: trigger
                )

                center.add(request, withCompletionHandler: nil)

                DispatchQueue.main.async {
                    self.nextReminderTime = Date().addingTimeInterval(delay)
                    self.nextReminderTitle = reminder.title
                }

                print("Smart reminder scheduled in \(reminder.delayMinutes) min: \(reminder.title)")
            } catch {
                self.scheduleFallbackReminder(
                    remainingCal: calorieTarget - currentCalories,
                    remainingProt: proteinTarget - currentProtein
                )
            }
        }
    }

    // Fallback if AI call fails
    private func scheduleFallbackReminder(remainingCal: Int, remainingProt: Double) {
        let center = UNUserNotificationCenter.current()

        let content = UNMutableNotificationContent()
        content.title = "🍽️ תזכורת אכילה"
        content.body = "עוד \(remainingCal) קלוריות ו-\(Int(remainingProt))g חלבון להיום. זמן לארוחה?"
        content.sound = mealSound

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5400, repeats: false)

        let request = UNNotificationRequest(
            identifier: smartReminderID,
            content: content,
            trigger: trigger
        )

        center.add(request, withCompletionHandler: nil)

        DispatchQueue.main.async {
            self.nextReminderTime = Date().addingTimeInterval(5400)
            self.nextReminderTitle = content.title
        }
    }

    // MARK: - Morning Kickoff
    func scheduleMorningReminder(store: FoodStore) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [morningReminderID])

        guard isAuthorized, store.reminderSettings.isEnabled else { return }

        var dateComponents = DateComponents()
        dateComponents.hour = 8
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

        let content = UNMutableNotificationContent()
        content.title = "☀️ בוקר טוב!"
        content.body = "היעד להיום: \(store.goals.calorieTarget) קלוריות ו-\(Int(store.goals.proteinTarget))g חלבון. יאללה!"
        content.sound = mealSound

        let request = UNNotificationRequest(
            identifier: morningReminderID,
            content: content,
            trigger: trigger
        )

        center.add(request, withCompletionHandler: nil)
    }
}

// MARK: - Show notifications even when app is in foreground
extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Vibrate when notification arrives in foreground
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        completionHandler([.banner, .sound])
    }
}
