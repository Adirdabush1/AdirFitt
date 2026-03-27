import Foundation
import SwiftUI
import Combine

struct FoodItem: Identifiable, Codable {
    let id: UUID
    var name: String
    var calories: Int
    var protein: Double
    var carbs: Double
    var fat: Double
    var weightGrams: Double?
    var imageData: Data?
    var date: Date

    init(id: UUID = UUID(), name: String, calories: Int, protein: Double = 0, carbs: Double = 0, fat: Double = 0, weightGrams: Double? = nil, imageData: Data? = nil, date: Date = Date()) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.weightGrams = weightGrams
        self.imageData = imageData
        self.date = date
    }
}

struct AIFoodAnalysis: Codable {
    let name: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let servingDescription: String
}

// MARK: - Daily Goals
struct DailyGoals: Codable {
    var calorieTarget: Int
    var proteinTarget: Double
    var carbsTarget: Double
    var fatTarget: Double

    static let `default` = DailyGoals(
        calorieTarget: 2000,
        proteinTarget: 150,
        carbsTarget: 250,
        fatTarget: 65
    )
}

// MARK: - Weight Plan
struct WeightPlan: Codable {
    var isEnabled: Bool
    var currentWeight: Double // kg
    var targetWeight: Double // kg
    var startDate: Date
    var targetDate: Date
    var weightLogs: [WeightLog]

    static let `default` = WeightPlan(
        isEnabled: false,
        currentWeight: 0,
        targetWeight: 0,
        startDate: Date(),
        targetDate: Date(),
        weightLogs: []
    )

    var isActive: Bool {
        isEnabled && currentWeight > 0 && targetWeight > 0 && targetDate > startDate
    }

    var isGaining: Bool {
        targetWeight > currentWeight
    }

    var totalKgToChange: Double {
        targetWeight - currentWeight
    }

    var totalDays: Int {
        max(1, Calendar.current.dateComponents([.day], from: startDate, to: targetDate).day ?? 1)
    }

    var daysElapsed: Int {
        max(0, Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0)
    }

    var daysRemaining: Int {
        max(0, totalDays - daysElapsed)
    }

    // How much kg should have changed by now (linear)
    var expectedProgressKg: Double {
        guard totalDays > 0 else { return 0 }
        return totalKgToChange * Double(daysElapsed) / Double(totalDays)
    }

    var expectedCurrentWeight: Double {
        currentWeight + expectedProgressKg
    }

    // Latest logged weight
    var latestWeight: Double {
        weightLogs.sorted(by: { $0.date > $1.date }).first?.weight ?? currentWeight
    }

    // Actual progress (0.0 to 1.0)
    var progress: Double {
        guard abs(totalKgToChange) > 0 else { return 0 }
        let actual = latestWeight - currentWeight
        return min(max(actual / totalKgToChange, 0), 1.0)
    }

    // Daily calorie surplus/deficit needed
    // 1 kg body weight ≈ 7700 calories
    var dailyCalorieAdjustment: Int {
        guard daysRemaining > 0 else { return 0 }
        let kgRemaining = targetWeight - latestWeight
        return Int((kgRemaining * 7700) / Double(daysRemaining))
    }

    // Suggested daily calories (TDEE + adjustment)
    // Rough TDEE estimate: weight * 33 for moderate activity
    var suggestedDailyCalories: Int {
        let tdee = Int(latestWeight * 33)
        return max(1200, tdee + dailyCalorieAdjustment)
    }

    // Suggested daily protein (2g per kg target weight for gaining, 2.2g for losing)
    var suggestedDailyProtein: Double {
        if isGaining {
            return targetWeight * 2.0
        } else {
            return latestWeight * 2.2
        }
    }
}

struct WeightLog: Codable, Identifiable {
    let id: UUID
    let weight: Double
    let date: Date

    init(id: UUID = UUID(), weight: Double, date: Date = Date()) {
        self.id = id
        self.weight = weight
        self.date = date
    }
}

// MARK: - Reminder Settings
struct ReminderSettings: Codable {
    var isEnabled: Bool
    var reminderHours: [Int]
    var mealsPerDay: Int

    static let `default` = ReminderSettings(
        isEnabled: false,
        reminderHours: [10, 13, 16, 19],
        mealsPerDay: 4
    )

    init(isEnabled: Bool, reminderHours: [Int], mealsPerDay: Int) {
        self.isEnabled = isEnabled
        self.reminderHours = reminderHours
        self.mealsPerDay = mealsPerDay
    }

    // For backwards compatibility with existing saved data
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        reminderHours = try container.decode([Int].self, forKey: .reminderHours)
        mealsPerDay = try container.decodeIfPresent(Int.self, forKey: .mealsPerDay) ?? 4
    }
}

// MARK: - Food Store
class FoodStore: ObservableObject {
    @Published var entries: [FoodItem] = [] {
        didSet { saveEntries() }
    }

    @Published var goals: DailyGoals = .default {
        didSet { saveGoals() }
    }

    @Published var weightPlan: WeightPlan = .default {
        didSet { saveWeightPlan() }
    }

    @Published var reminderSettings: ReminderSettings = .default {
        didSet {
            saveReminders()
            if reminderSettings.isEnabled {
                NotificationManager.shared.scheduleSmartReminder(store: self)
                if reminderSettings.reminderHours.contains(8) {
                    NotificationManager.shared.scheduleMorningReminder(store: self)
                }
            }
        }
    }

    init() {
        loadEntries()
        loadGoals()
        loadWeightPlan()
        loadReminders()
    }

    // MARK: - Today's Data
    var todayEntries: [FoodItem] {
        let calendar = Calendar.current
        return entries.filter { calendar.isDateInToday($0.date) }
    }

    var todayCalories: Int {
        todayEntries.reduce(0) { $0 + $1.calories }
    }

    var todayProtein: Double {
        todayEntries.reduce(0) { $0 + $1.protein }
    }

    var todayCarbs: Double {
        todayEntries.reduce(0) { $0 + $1.carbs }
    }

    var todayFat: Double {
        todayEntries.reduce(0) { $0 + $1.fat }
    }

    // MARK: - Remaining
    var remainingCalories: Int {
        max(0, goals.calorieTarget - todayCalories)
    }

    var remainingProtein: Double {
        max(0, goals.proteinTarget - todayProtein)
    }

    var remainingCarbs: Double {
        max(0, goals.carbsTarget - todayCarbs)
    }

    var remainingFat: Double {
        max(0, goals.fatTarget - todayFat)
    }

    // MARK: - Progress (0.0 to 1.0)
    var calorieProgress: Double {
        guard goals.calorieTarget > 0 else { return 0 }
        return min(Double(todayCalories) / Double(goals.calorieTarget), 1.0)
    }

    var proteinProgress: Double {
        guard goals.proteinTarget > 0 else { return 0 }
        return min(todayProtein / goals.proteinTarget, 1.0)
    }

    var carbsProgress: Double {
        guard goals.carbsTarget > 0 else { return 0 }
        return min(todayCarbs / goals.carbsTarget, 1.0)
    }

    var fatProgress: Double {
        guard goals.fatTarget > 0 else { return 0 }
        return min(todayFat / goals.fatTarget, 1.0)
    }

    // MARK: - Actions
    func add(_ item: FoodItem) {
        entries.append(item)
        // Ask AI when to send next reminder
        NotificationManager.shared.scheduleSmartReminder(store: self)
    }

    func delete(_ item: FoodItem) {
        entries.removeAll { $0.id == item.id }
    }

    func entriesFor(date: Date) -> [FoodItem] {
        let calendar = Calendar.current
        return entries.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    func caloriesFor(date: Date) -> Int {
        entriesFor(date: date).reduce(0) { $0 + $1.calories }
    }

    func proteinFor(date: Date) -> Double {
        entriesFor(date: date).reduce(0) { $0 + $1.protein }
    }

    // MARK: - Weight Plan Actions
    func logWeight(_ weight: Double) {
        weightPlan.weightLogs.append(WeightLog(weight: weight))
    }

    func deleteWeightLog(_ log: WeightLog) {
        weightPlan.weightLogs.removeAll { $0.id == log.id }
    }

    func updateWeightLog(_ log: WeightLog, newWeight: Double) {
        if let index = weightPlan.weightLogs.firstIndex(where: { $0.id == log.id }) {
            weightPlan.weightLogs[index] = WeightLog(id: log.id, weight: newWeight, date: log.date)
        }
    }

    // Apply weight plan suggestions to daily goals
    func applyWeightPlanToGoals() {
        guard weightPlan.isActive else { return }
        goals.calorieTarget = weightPlan.suggestedDailyCalories
        goals.proteinTarget = weightPlan.suggestedDailyProtein
    }

    // MARK: - Persistence
    private func fileURL(_ name: String) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(name)
    }

    private func saveEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL("food_entries.json"))
        }
    }

    private func loadEntries() {
        guard let data = try? Data(contentsOf: fileURL("food_entries.json")),
              let decoded = try? JSONDecoder().decode([FoodItem].self, from: data) else { return }
        entries = decoded
    }

    private func saveGoals() {
        if let data = try? JSONEncoder().encode(goals) {
            try? data.write(to: fileURL("daily_goals.json"))
        }
    }

    private func loadGoals() {
        guard let data = try? Data(contentsOf: fileURL("daily_goals.json")),
              let decoded = try? JSONDecoder().decode(DailyGoals.self, from: data) else { return }
        goals = decoded
    }

    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminderSettings) {
            try? data.write(to: fileURL("reminder_settings.json"))
        }
    }

    private func saveWeightPlan() {
        if let data = try? JSONEncoder().encode(weightPlan) {
            try? data.write(to: fileURL("weight_plan.json"))
        }
    }

    private func loadWeightPlan() {
        guard let data = try? Data(contentsOf: fileURL("weight_plan.json")),
              let decoded = try? JSONDecoder().decode(WeightPlan.self, from: data) else { return }
        weightPlan = decoded
    }

    private func loadReminders() {
        guard let data = try? Data(contentsOf: fileURL("reminder_settings.json")),
              let decoded = try? JSONDecoder().decode(ReminderSettings.self, from: data) else { return }
        reminderSettings = decoded
    }
}
