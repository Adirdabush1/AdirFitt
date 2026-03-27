import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: FoodStore
    @Binding var selectedTab: AppTab
    @StateObject private var notificationManager = NotificationManager.shared
    @State private var apiKey: String = ""
    @State private var saved = false
    @State private var newWeightText: String = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        weightPlanSection.slideUpAppear(delay: 0)
                        goalsSection.slideUpAppear(delay: 0.1)
                        remindersSection.slideUpAppear(delay: 0.2)
                        apiSection.slideUpAppear(delay: 0.3)
                        aboutSection.slideUpAppear(delay: 0.4)
                        Color.clear.frame(height: 80)
                    }
                    .padding()
                    .padding(.top, 8)
                }
            }
            .navigationTitle("SETTINGS")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selectedTab = .scan }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left").font(.system(size: 14, weight: .bold))
                            Image(systemName: "camera.fill").font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(Color(hex: "FF6B35"))
                    }
                }
            }
            .onAppear {
                if AIService.hasValidKey { apiKey = AIService.apiKey }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Weight Plan
    private var weightPlanSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            gymSectionHeader(title: "WEIGHT PLAN", color: Color(hex: "9B59B6"))

            Toggle(isOn: $store.weightPlan.isEnabled) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: "9B59B6")).frame(width: 4, height: 20)
                    Text("Track Weight")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
            .tint(Color(hex: "9B59B6"))

            if store.weightPlan.isEnabled {
                HStack(spacing: 16) {
                    weightBox(label: "CURRENT", value: store.weightPlan.latestWeight, unit: "kg", colors: AppTheme.proteinColors)
                    weightBox(label: "TARGET", value: store.weightPlan.targetWeight, unit: "kg", colors: AppTheme.carbsColors)
                }

                if store.weightPlan.isActive {
                    HStack(spacing: 16) {
                        ZStack {
                            AnimatedRing(
                                progress: store.weightPlan.progress, lineWidth: 10, size: 80,
                                gradient: [Color(hex: "9B59B6"), Color(hex: "8E44AD")],
                                glowColor: .purple, showGlow: false
                            )
                            Text("\(Int(store.weightPlan.progress * 100))%")
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            statRow(label: "\(store.weightPlan.daysRemaining) days left", color: .secondary)
                            statRow(label: "\(store.weightPlan.suggestedDailyCalories) kcal/day", color: Color(hex: "FF6B35"))
                            if store.weightPlan.isGaining {
                                Text("GAINING PHASE")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .tracking(0.8)
                                    .foregroundColor(AppTheme.carbsColor)
                            } else {
                                Text("CUTTING PHASE")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .tracking(0.8)
                                    .foregroundColor(AppTheme.proteinColor)
                            }
                        }
                    }

                    Button {
                        store.applyWeightPlanToGoals()
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.fill").font(.system(size: 14, weight: .bold))
                            Text("APPLY SUGGESTED GOALS")
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .tracking(0.5)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(hex: "9B59B6").opacity(0.1))
                        .foregroundColor(Color(hex: "9B59B6"))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color(hex: "9B59B6").opacity(0.2), lineWidth: 1)
                        )
                    }
                }

                // Log weight
                VStack(alignment: .leading, spacing: 8) {
                    Text("LOG TODAY'S WEIGHT")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1)
                        .foregroundColor(.secondary)

                    HStack(spacing: 10) {
                        HStack {
                            Image(systemName: "scalemass").foregroundColor(Color(hex: "9B59B6")).font(.system(size: 14, weight: .bold))
                            TextField("e.g. 75.5", text: $newWeightText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                        .padding(12)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("kg")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(.secondary)

                        Button {
                            if let w = Double(newWeightText), w > 0 {
                                store.logWeight(w)
                                newWeightText = ""
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(
                                    LinearGradient(colors: [Color(hex: "9B59B6"), Color(hex: "8E44AD")], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                        }
                    }
                }

                if !store.weightPlan.isActive {
                    VStack(spacing: 10) {
                        GoalRowDouble(label: "Current weight", unit: "kg", value: $store.weightPlan.currentWeight, icon: "figure.stand", color: AppTheme.proteinColor)
                        Divider()
                        GoalRowDouble(label: "Target weight", unit: "kg", value: $store.weightPlan.targetWeight, icon: "flag.fill", color: AppTheme.carbsColor)
                        Divider()
                        DatePicker("Start date", selection: $store.weightPlan.startDate, displayedComponents: .date)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                        Divider()
                        DatePicker("Target date", selection: $store.weightPlan.targetDate, displayedComponents: .date)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }
                }

                // Weight history
                if !store.weightPlan.weightLogs.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("WEIGHT HISTORY")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1)
                            .foregroundColor(.secondary)

                        let sortedLogs = store.weightPlan.weightLogs.sorted { $0.date > $1.date }
                        ForEach(sortedLogs) { log in
                            WeightLogRow(log: log, store: store)
                        }
                    }
                }
            }
        }
        .elevatedCard()
    }

    private func weightBox(label: String, value: Double, unit: String, colors: [Color]) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(1)
                .foregroundColor(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value > 0 ? String(format: "%.1f", value) : "--")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                Text(unit)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(colors.first?.opacity(0.06) ?? Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func statRow(label: String, color: Color) -> some View {
        Text(label)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(color)
    }

    // MARK: - Goals
    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            gymSectionHeader(title: "DAILY GOALS", color: Color(hex: "FF6B35"))

            VStack(spacing: 12) {
                GoalRow(label: "Calories", unit: "kcal", value: $store.goals.calorieTarget, icon: "flame.fill", color: Color(hex: "FF6B35"))
                Divider()
                GoalRowDouble(label: "Protein", unit: "g", value: $store.goals.proteinTarget, icon: "p.circle.fill", color: AppTheme.proteinColor)
                Divider()
                GoalRowDouble(label: "Carbs", unit: "g", value: $store.goals.carbsTarget, icon: "c.circle.fill", color: AppTheme.carbsColor)
                Divider()
                GoalRowDouble(label: "Fat", unit: "g", value: $store.goals.fatTarget, icon: "f.circle.fill", color: AppTheme.fatColor)
            }

            Text("Set your daily nutrition targets")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .elevatedCard()
    }

    // MARK: - Reminders
    private var remindersSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            gymSectionHeader(title: "SMART REMINDERS", color: Color(hex: "9B59B6"))

            Toggle(isOn: $store.reminderSettings.isEnabled) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: "9B59B6")).frame(width: 4, height: 20)
                    Text("Enable Reminders")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
            .tint(Color(hex: "FF6B35"))
            .onChange(of: store.reminderSettings.isEnabled) { newValue in
                if newValue && !notificationManager.isAuthorized {
                    notificationManager.requestPermission { granted in
                        if !granted { store.reminderSettings.isEnabled = false }
                    }
                }
            }

            if store.reminderSettings.isEnabled {
                // Meals per day selector
                VStack(alignment: .leading, spacing: 10) {
                    Text("MEALS PER DAY")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1)
                        .foregroundColor(.secondary)

                    HStack(spacing: 8) {
                        ForEach([3, 4, 5, 6], id: \.self) { count in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    store.reminderSettings.mealsPerDay = count
                                }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                VStack(spacing: 4) {
                                    Text("\(count)")
                                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                                    Text(mealLabel(count))
                                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                                        .tracking(0.5)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    store.reminderSettings.mealsPerDay == count
                                        ? AnyShapeStyle(LinearGradient(colors: [Color(hex: "9B59B6"), Color(hex: "8E44AD")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        : AnyShapeStyle(Color(.systemGray6))
                                )
                                .foregroundColor(store.reminderSettings.mealsPerDay == count ? .white : .primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .shadow(color: store.reminderSettings.mealsPerDay == count ? Color(hex: "9B59B6").opacity(0.25) : .clear, radius: 6, x: 0, y: 3)
                            }
                        }
                    }

                    // Show meal schedule
                    let schedule = mealSchedule(for: store.reminderSettings.mealsPerDay)
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2).fill(Color(hex: "9B59B6")).frame(width: 3, height: 14)
                        Text(schedule)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(LinearGradient(colors: [Color(hex: "9B59B6"), Color(hex: "8E44AD")], startPoint: .top, endPoint: .bottom))
                        .frame(width: 4, height: 40)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("AI SMART REMINDERS")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .tracking(0.5)
                        Text("The AI learns your eating patterns and reminds you at the right time")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(14)
                .background(Color(hex: "9B59B6").opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Toggle(isOn: Binding(
                    get: { store.reminderSettings.reminderHours.contains(8) },
                    set: { newValue in
                        if newValue {
                            if !store.reminderSettings.reminderHours.contains(8) {
                                store.reminderSettings.reminderHours.append(8)
                            }
                            NotificationManager.shared.scheduleMorningReminder(store: store)
                        } else {
                            store.reminderSettings.reminderHours.removeAll { $0 == 8 }
                        }
                    }
                )) {
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2).fill(Color(hex: "FF6B35")).frame(width: 4, height: 20)
                        Text("Morning reminder (8:00)")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                }
                .tint(Color(hex: "FF6B35"))
                .transition(.opacity.combined(with: .move(edge: .top)))

                // Next reminder status
                if let nextTime = notificationManager.nextReminderTime {
                    let isPast = nextTime < Date()
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(isPast ? Color(.systemGray4) : Color(hex: "43E97B"))
                            .frame(width: 4, height: 36)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(isPast ? "LAST REMINDER SENT" : "NEXT REMINDER")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .tracking(1)
                                .foregroundColor(.secondary)
                            HStack(spacing: 6) {
                                Image(systemName: isPast ? "checkmark.circle.fill" : "clock.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(isPast ? Color(.systemGray4) : Color(hex: "43E97B"))
                                Text(nextTime, style: .time)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                            }
                        }
                        Spacer()
                        if let title = notificationManager.nextReminderTitle {
                            Text(title)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(12)
                    .background(Color(hex: "43E97B").opacity(isPast ? 0.03 : 0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }

            // Notification permission status
            if store.reminderSettings.isEnabled {
                // Permission status
                HStack(spacing: 10) {
                    Circle()
                        .fill(notificationManager.isAuthorized ? Color(hex: "43E97B") : Color(hex: "F5515F"))
                        .frame(width: 8, height: 8)
                    Text(notificationManager.isAuthorized ? "NOTIFICATIONS ENABLED" : "NOTIFICATIONS BLOCKED")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(0.8)
                        .foregroundColor(notificationManager.isAuthorized ? Color(hex: "43E97B") : Color(hex: "F5515F"))
                    Spacer()
                    if !notificationManager.isAuthorized {
                        Button("Enable") {
                            notificationManager.requestPermission { _ in }
                        }
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(hex: "FF6B35"))
                    }
                }
                .padding(12)
                .background((notificationManager.isAuthorized ? Color(hex: "43E97B") : Color(hex: "F5515F")).opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Test button
                Button {
                    if !notificationManager.isAuthorized {
                        notificationManager.requestPermission { granted in
                            if granted {
                                notificationManager.sendTestReminder()
                            }
                        }
                    } else {
                        notificationManager.sendTestReminder()
                    }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "bell.and.waves.left.and.right")
                            .font(.system(size: 14, weight: .bold))
                        Text("TEST REMINDER (5 SEC)")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(hex: "9B59B6").opacity(0.1))
                    .foregroundColor(Color(hex: "9B59B6"))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color(hex: "9B59B6").opacity(0.2), lineWidth: 1)
                    )
                }
            }

            Text("After each meal, the AI decides when to remind you based on your eating pattern")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .elevatedCard()
        .onAppear {
            notificationManager.loadPendingReminders()
        }
    }

    // MARK: - API
    private var apiSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            gymSectionHeader(title: "AI CONFIG", color: AppTheme.proteinColor)

            VStack(alignment: .leading, spacing: 10) {
                Text("CLAUDE API KEY")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .tracking(1)

                HStack {
                    RoundedRectangle(cornerRadius: 2).fill(AppTheme.proteinColor).frame(width: 4, height: 20)
                    SecureField("sk-ant-...", text: $apiKey)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .disableAutocorrection(true)
                        .autocapitalization(.none)
                }
                .padding(14)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Text("Get your key from console.anthropic.com")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Button {
                AIService.setAPIKey(apiKey)
                saved = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saved = false }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: saved ? "checkmark.circle.fill" : "square.and.arrow.down.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text(saved ? "SAVED!" : "SAVE API KEY")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .tracking(0.8)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(saved ? Color(hex: "43E97B").opacity(0.15) : nil)
                .background(saved ? nil : AppTheme.heroGradient)
                .foregroundColor(saved ? AppTheme.carbsColor : .white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: saved ? .clear : Color(hex: "FF6B35").opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .animation(.spring(response: 0.3), value: saved)

            Text("Your API key is stored locally on your device")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .elevatedCard()
    }

    // MARK: - About
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            gymSectionHeader(title: "ABOUT", color: .gray)

            VStack(spacing: 0) {
                aboutRow(label: "App", value: "AdirFitt", color: Color(hex: "FF6B35"))
                Divider().padding(.leading, 16)
                aboutRow(label: "AI Model", value: "Claude Haiku", color: Color(hex: "9B59B6"))
                Divider().padding(.leading, 16)
                aboutRow(label: "Built with", value: "SwiftUI", color: AppTheme.proteinColor)
            }
        }
        .elevatedCard()
    }

    // MARK: - Meal Helpers
    private func mealLabel(_ count: Int) -> String {
        switch count {
        case 3: return "MEALS"
        case 4: return "MEALS"
        case 5: return "MEALS"
        case 6: return "MEALS"
        default: return "MEALS"
        }
    }

    private func mealSchedule(for count: Int) -> String {
        switch count {
        case 3: return "Breakfast, Lunch, Dinner"
        case 4: return "Breakfast, Lunch, Snack, Dinner"
        case 5: return "Breakfast, Snack, Lunch, Snack, Dinner"
        case 6: return "Breakfast, Snack, Lunch, Snack, Dinner, Snack"
        default: return ""
        }
    }

    // MARK: - Helpers
    private func gymSectionHeader(title: String, color: Color) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [color, color.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                .frame(width: 4, height: 24)
            Text(title)
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .tracking(1.5)
        }
    }

    private func aboutRow(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: 18)
            Text(label)
                .font(.system(size: 15, weight: .medium, design: .rounded))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 10)
    }
}

// MARK: - Goal Input Rows
struct GoalRow: View {
    let label: String
    let unit: String
    @Binding var value: Int
    let icon: String
    let color: Color
    @State private var text: String = ""

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: 20)
            Text(label)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
            Spacer()
            HStack(spacing: 6) {
                TextField("0", text: $text)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .frame(width: 60)
                    .onChange(of: text) { newValue in
                        if let num = Int(newValue) { value = num }
                    }
                Text(unit)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .onAppear { text = "\(value)" }
    }
}

struct GoalRowDouble: View {
    let label: String
    let unit: String
    @Binding var value: Double
    let icon: String
    let color: Color
    @State private var text: String = ""

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: 20)
            Text(label)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
            Spacer()
            HStack(spacing: 6) {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .frame(width: 60)
                    .onChange(of: text) { newValue in
                        if let num = Double(newValue) { value = num }
                    }
                Text(unit)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .onAppear { text = "\(Int(value))" }
    }
}

// MARK: - Weight Log Row (edit + delete)
struct WeightLogRow: View {
    let log: WeightLog
    @ObservedObject var store: FoodStore
    @State private var isEditing = false
    @State private var editText = ""

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: log.date)
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: "9B59B6"))
                .frame(width: 3, height: 30)

            if isEditing {
                HStack {
                    TextField("kg", text: $editText)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .frame(width: 60)
                    Text("kg")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(hex: "9B59B6").opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8))

                Spacer()

                Button {
                    if let w = Double(editText), w > 0 {
                        store.updateWeightLog(log, newWeight: w)
                        isEditing = false
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(hex: "43E97B"))
                }

                Button {
                    isEditing = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "%.1f kg", log.weight))
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                    Text(dateString)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button {
                    editText = String(format: "%.1f", log.weight)
                    isEditing = true
                } label: {
                    Image(systemName: "pencil.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(hex: "9B59B6").opacity(0.6))
                }

                Button {
                    withAnimation {
                        store.deleteWeightLog(log)
                    }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    Image(systemName: "trash.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(hex: "F5515F").opacity(0.6))
                }
            }
        }
        .padding(12)
        .background(Color(.systemGray6).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
