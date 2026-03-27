import SwiftUI

struct DailyLogView: View {
    @EnvironmentObject private var store: FoodStore
    @Binding var selectedTab: AppTab
    @State private var selectedDate = Date()
    @State private var showConfetti = false
    @State private var previousProgress: Double = 0

    private var isToday: Bool { Calendar.current.isDateInToday(selectedDate) }
    private var entries: [FoodItem] { store.entriesFor(date: selectedDate) }
    private var totalCalories: Int { entries.reduce(0) { $0 + $1.calories } }
    private var totalProtein: Double { entries.reduce(0) { $0 + $1.protein } }
    private var totalCarbs: Double { entries.reduce(0) { $0 + $1.carbs } }
    private var totalFat: Double { entries.reduce(0) { $0 + $1.fat } }

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        datePickerSection.slideUpAppear(delay: 0)

                        if isToday {
                            todayProgressCard.slideUpAppear(delay: 0.1)
                            motivationBanner.slideUpAppear(delay: 0.2)
                        } else {
                            daySummaryCard.slideUpAppear(delay: 0.1)
                        }

                        if entries.isEmpty {
                            emptyState.slideUpAppear(delay: 0.3)
                        } else {
                            foodList.slideUpAppear(delay: 0.3)
                        }

                        Color.clear.frame(height: 80)
                    }
                    .padding(.top, 8)
                }

                if showConfetti {
                    ConfettiView().ignoresSafeArea()
                }
            }
            .navigationTitle("DAILY LOG")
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
            .onChange(of: store.calorieProgress) { newProgress in
                if newProgress >= 1.0 && previousProgress < 1.0 {
                    showConfetti = true
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { showConfetti = false }
                }
                previousProgress = newProgress
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Date Picker
    private var datePickerSection: some View {
        HStack {
            Button {
                withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color(hex: "FF6B35"))
                    .frame(width: 44, height: 44)
                    .background(Color(hex: "FF6B35").opacity(0.1))
                    .clipShape(Circle())
            }
            Spacer()
            VStack(spacing: 2) {
                if isToday {
                    Text("TODAY")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundColor(Color(hex: "FF6B35"))
                }
                Text(selectedDate, style: .date)
                    .font(.system(size: isToday ? 12 : 16, weight: isToday ? .medium : .bold, design: .rounded))
                    .foregroundColor(isToday ? .secondary : .primary)
            }
            Spacer()
            Button {
                withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color(hex: "FF6B35"))
                    .frame(width: 44, height: 44)
                    .background(Color(hex: "FF6B35").opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    // MARK: - Today Progress
    private var todayProgressCard: some View {
        VStack(spacing: 20) {
            HStack(spacing: 24) {
                ZStack {
                    AnimatedRing(
                        progress: store.calorieProgress,
                        lineWidth: 16,
                        size: 140,
                        gradient: store.calorieProgress >= 1.0 ? AppTheme.carbsColors : AppTheme.calorieColors,
                        glowColor: store.calorieProgress >= 1.0 ? AppTheme.carbsColor : AppTheme.accent
                    )
                    VStack(spacing: 2) {
                        AnimatedCounter(
                            value: store.todayCalories,
                            font: .system(size: 32, weight: .heavy, design: .rounded),
                            color: .primary
                        )
                        Text("/ \(store.goals.calorieTarget)")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                        Text("KCAL")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(1)
                            .foregroundColor(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    if store.remainingCalories > 0 {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("REMAINING")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .tracking(1)
                                .foregroundColor(.secondary)
                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                Text("\(store.remainingCalories)")
                                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                                    .foregroundColor(Color(hex: "FF6B35"))
                                Text("kcal")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                        }
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(AppTheme.carbsColor)
                            Text("GOAL\nREACHED!")
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                .tracking(0.5)
                                .foregroundColor(AppTheme.carbsColor)
                        }
                    }

                    Text("\(Int(store.calorieProgress * 100))% of daily goal")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }

            // Gradient divider
            Rectangle()
                .fill(LinearGradient(colors: [.clear, Color(hex: "FF6B35").opacity(0.3), .clear], startPoint: .leading, endPoint: .trailing))
                .frame(height: 2)

            // Macro bars
            VStack(spacing: 14) {
                MacroProgressRow(name: "CALORIES", current: Double(store.todayCalories), target: Double(store.goals.calorieTarget), gradient: AppTheme.calorieColors, unit: "kcal")
                MacroProgressRow(name: "PROTEIN", current: store.todayProtein, target: store.goals.proteinTarget, gradient: AppTheme.proteinColors, unit: "g")
                MacroProgressRow(name: "CARBS", current: store.todayCarbs, target: store.goals.carbsTarget, gradient: AppTheme.carbsColors, unit: "g")
                MacroProgressRow(name: "FAT", current: store.todayFat, target: store.goals.fatTarget, gradient: AppTheme.fatColors, unit: "g")
            }
        }
        .elevatedCard()
        .padding(.horizontal)
    }

    // MARK: - Day Summary (non-today)
    private var daySummaryCard: some View {
        let calProgress = store.goals.calorieTarget > 0 ? min(Double(totalCalories) / Double(store.goals.calorieTarget), 1.0) : 0.0
        return VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundColor(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(totalCalories)")
                            .font(.system(size: 42, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(hex: "FF6B35"))
                        Text("kcal")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                ZStack {
                    AnimatedRing(
                        progress: calProgress,
                        lineWidth: 10,
                        size: 70,
                        gradient: AppTheme.calorieColors,
                        showGlow: false
                    )
                    Text("\(Int(calProgress * 100))%")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                }
            }

            Rectangle()
                .fill(LinearGradient(colors: [.clear, Color(hex: "FF6B35").opacity(0.3), .clear], startPoint: .leading, endPoint: .trailing))
                .frame(height: 2)

            HStack {
                MacroSmall(name: "PROTEIN", value: totalProtein, gradient: AppTheme.proteinColors)
                Spacer()
                MacroSmall(name: "CARBS", value: totalCarbs, gradient: AppTheme.carbsColors)
                Spacer()
                MacroSmall(name: "FAT", value: totalFat, gradient: AppTheme.fatColors)
            }
        }
        .elevatedCard()
        .padding(.horizontal)
    }

    // MARK: - Motivation Banner
    private var motivationBanner: some View {
        Group {
            if store.todayCalories == 0 {
                motivationCard(
                    gradient: AppTheme.calorieColors,
                    title: "START YOUR DAY!",
                    message: "Goal: \(store.goals.calorieTarget) kcal | \(Int(store.goals.proteinTarget))g protein"
                )
            } else if store.calorieProgress < 0.3 {
                motivationCard(
                    gradient: AppTheme.proteinColors,
                    title: "KEEP PUSHING!",
                    message: "\(store.remainingCalories) kcal and \(Int(store.remainingProtein))g protein remaining"
                )
            } else if store.calorieProgress < 0.7 {
                motivationCard(
                    gradient: [Color(hex: "9B59B6"), Color(hex: "8E44AD")],
                    title: "HALFWAY THERE!",
                    message: "\(store.remainingCalories) kcal | \(Int(store.remainingProtein))g protein left"
                )
            } else if store.calorieProgress < 1.0 {
                motivationCard(
                    gradient: [Color(hex: "FFD700"), Color(hex: "FF8C00")],
                    title: "ALMOST THERE!",
                    message: "Just \(store.remainingCalories) kcal and \(Int(store.remainingProtein))g protein to go!"
                )
            } else {
                motivationCard(
                    gradient: AppTheme.carbsColors,
                    title: "GOAL CRUSHED!",
                    message: "\(store.todayCalories) kcal | \(Int(store.todayProtein))g protein consumed today!"
                )
            }
        }
    }

    private func motivationCard(gradient: [Color], title: String, message: String) -> some View {
        HStack(spacing: 16) {
            // Vertical accent bar
            RoundedRectangle(cornerRadius: 3)
                .fill(LinearGradient(colors: gradient, startPoint: .top, endPoint: .bottom))
                .frame(width: 5, height: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                Text(message)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .elevatedCard(cornerRadius: 18)
        .padding(.horizontal)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color(hex: "FF6B35").opacity(0.06))
                    .frame(width: 120, height: 120)
                Image(systemName: "tray")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(AppTheme.heroGradient)
            }
            .breathingGlow(color: Color(hex: "FF6B35"), radius: 20)

            VStack(spacing: 6) {
                Text("NO FOOD LOGGED")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .tracking(1)
                Text("Scan food to start tracking")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    // MARK: - Food List
    private var foodList: some View {
        VStack(spacing: 0) {
            HStack {
                GymSectionHeader("Today's Meals")
                Spacer()
                Text("\(entries.count) items")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray5))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 10)

            VStack(spacing: 0) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    FoodEntryRow(entry: entry)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    if index < entries.count - 1 {
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, Color(.separator).opacity(0.5), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 24)
                    }
                }
            }
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius))
            .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: 8)
            .padding(.horizontal)
        }
    }
}

// MARK: - Macro Progress Row
struct MacroProgressRow: View {
    let name: String
    let current: Double
    let target: Double
    let gradient: [Color]
    var icon: String = ""
    let unit: String

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(current / target, 1.0)
    }

    @State private var animatedProgress: Double = 0

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text(name)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(current)) / \(Int(target)) \(unit)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(progress >= 1.0 ? AppTheme.carbsColor : gradient.first ?? .blue)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill((gradient.first ?? .blue).opacity(0.1))
                        .frame(height: 10)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: progress >= 1.0 ? AppTheme.carbsColors : gradient,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * animatedProgress, height: 10)
                        .shadow(color: (gradient.first ?? .blue).opacity(0.3), radius: 4, x: 0, y: 2)
                }
            }
            .frame(height: 10)
        }
        .onAppear {
            withAnimation(.spring(response: 1.0, dampingFraction: 0.8).delay(0.2)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { newValue in
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animatedProgress = newValue
            }
        }
    }
}

struct MacroSmall: View {
    let name: String
    let value: Double
    let gradient: [Color]

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(String(format: "%.0f", value))
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(gradient.first ?? .blue)
                Text("g")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            Text(name)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundColor(.secondary)
        }
    }
}

struct FoodEntryRow: View {
    let entry: FoodItem

    var body: some View {
        HStack(spacing: 14) {
            if let data = entry.imageData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(hex: "FF6B35").opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.1), radius: 6, x: 0, y: 3)
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(colors: [Color(.systemGray5), Color(.systemGray6)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 58, height: 58)
                    .overlay(
                        Image(systemName: "fork.knife")
                            .font(.system(size: 20, weight: .light))
                            .foregroundColor(.secondary)
                    )
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.name)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                HStack(spacing: 8) {
                    macroTag("P", value: entry.protein, colors: AppTheme.proteinColors)
                    macroTag("C", value: entry.carbs, colors: AppTheme.carbsColors)
                    macroTag("F", value: entry.fat, colors: AppTheme.fatColors)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(entry.calories)")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.heroGradient)
                Text("KCAL")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func macroTag(_ letter: String, value: Double, colors: [Color]) -> some View {
        HStack(spacing: 2) {
            Text(letter)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            Text("\(String(format: "%.0f", value))g")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(colors.first?.opacity(0.08) ?? Color.clear)
        .clipShape(Capsule())
    }
}
