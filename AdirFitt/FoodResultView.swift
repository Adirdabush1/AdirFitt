import SwiftUI

struct FoodResultView: View {
    @EnvironmentObject private var store: FoodStore
    let analysis: AIFoodAnalysis
    let image: UIImage?
    let onAdd: (AIFoodAnalysis) -> Void
    @Environment(\.presentationMode) private var presentationMode

    @State private var editedName: String = ""
    @State private var editedCalories: String = ""
    @State private var editedProtein: String = ""
    @State private var editedCarbs: String = ""
    @State private var editedFat: String = ""
    @State private var isEditing = false

    private var currentAnalysis: AIFoodAnalysis {
        AIFoodAnalysis(
            name: editedName.isEmpty ? analysis.name : editedName,
            calories: Int(editedCalories) ?? analysis.calories,
            protein: Double(editedProtein) ?? analysis.protein,
            carbs: Double(editedCarbs) ?? analysis.carbs,
            fat: Double(editedFat) ?? analysis.fat,
            servingDescription: analysis.servingDescription
        )
    }

    private var newCalorieTotal: Int { store.todayCalories + currentAnalysis.calories }
    private var newCalorieProgress: Double {
        guard store.goals.calorieTarget > 0 else { return 0 }
        return min(Double(newCalorieTotal) / Double(store.goals.calorieTarget), 1.0)
    }
    private var newProteinTotal: Double { store.todayProtein + currentAnalysis.protein }
    private var newCarbsTotal: Double { store.todayCarbs + currentAnalysis.carbs }
    private var newFatTotal: Double { store.todayFat + currentAnalysis.fat }

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Hero image
                        if let image = image {
                            ZStack(alignment: .bottomLeading) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxHeight: 240)
                                    .clipShape(RoundedRectangle(cornerRadius: 28))
                                    .overlay(
                                        LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                                            .clipShape(RoundedRectangle(cornerRadius: 28))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 28)
                                            .stroke(
                                                LinearGradient(colors: [Color(hex: "FF6B35").opacity(0.4), .clear], startPoint: .topLeading, endPoint: .bottomTrailing),
                                                lineWidth: 2
                                            )
                                    )
                                    .shadow(color: Color(hex: "FF6B35").opacity(0.2), radius: 20, x: 0, y: 10)

                                VStack(alignment: .leading, spacing: 6) {
                                    if isEditing {
                                        TextField("Food name", text: $editedName)
                                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                                            .foregroundColor(.white)
                                    } else {
                                        Text(currentAnalysis.name)
                                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                                            .foregroundColor(.white)
                                    }
                                    Text(analysis.servingDescription)
                                        .font(.system(size: 14, weight: .medium, design: .rounded))
                                        .foregroundColor(.white.opacity(0.8))
                                }
                                .padding(24)
                            }
                            .bounceAppear(delay: 0.1)
                        } else {
                            VStack(spacing: 6) {
                                if isEditing {
                                    TextField("Food name", text: $editedName)
                                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                                        .multilineTextAlignment(.center)
                                } else {
                                    Text(currentAnalysis.name)
                                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                                }
                                Text(analysis.servingDescription)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            .bounceAppear(delay: 0.1)
                        }

                        // Edit toggle
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { isEditing.toggle() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: isEditing ? "checkmark.circle.fill" : "pencil.circle.fill")
                                    .font(.system(size: 16, weight: .bold))
                                Text(isEditing ? "DONE" : "EDIT VALUES")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .tracking(0.8)
                            }
                            .foregroundColor(isEditing ? AppTheme.carbsColor : Color(hex: "FF6B35"))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background((isEditing ? AppTheme.carbsColor : Color(hex: "FF6B35")).opacity(0.1))
                            .clipShape(Capsule())
                        }

                        if isEditing {
                            editableNutritionCard.slideUpAppear(delay: 0.1)
                        } else {
                            // Calorie ring
                            ZStack {
                                AnimatedRing(
                                    progress: min(Double(currentAnalysis.calories) / 2000.0, 1.0),
                                    lineWidth: 16,
                                    size: 160,
                                    gradient: AppTheme.calorieColors
                                )
                                VStack(spacing: 2) {
                                    AnimatedCounter(
                                        value: currentAnalysis.calories,
                                        font: .system(size: 44, weight: .heavy, design: .rounded),
                                        color: .primary
                                    )
                                    Text("KCAL")
                                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                                        .tracking(1.5)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .bounceAppear(delay: 0.2)

                            // Macro cards
                            HStack(spacing: 12) {
                                MacroResultCard(name: "PROTEIN", value: currentAnalysis.protein, gradient: AppTheme.proteinColors, unit: "g")
                                    .bounceAppear(delay: 0.3)
                                MacroResultCard(name: "CARBS", value: currentAnalysis.carbs, gradient: AppTheme.carbsColors, unit: "g")
                                    .bounceAppear(delay: 0.4)
                                MacroResultCard(name: "FAT", value: currentAnalysis.fat, gradient: AppTheme.fatColors, unit: "g")
                                    .bounceAppear(delay: 0.5)
                            }
                        }

                        // Daily preview
                        dailyPreviewCard.slideUpAppear(delay: 0.5)

                        // Buttons
                        VStack(spacing: 12) {
                            Button {
                                onAdd(currentAnalysis)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "plus.circle.fill").font(.system(size: 20, weight: .bold))
                                    Text("ADD TO LOG")
                                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                                        .tracking(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                                .background(AppTheme.heroGradient)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .shadow(color: Color(hex: "FF6B35").opacity(0.45), radius: 16, x: 0, y: 8)
                            }

                            Button {
                                presentationMode.wrappedValue.dismiss()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "camera.fill").font(.system(size: 14, weight: .bold))
                                    Text("SCAN AGAIN")
                                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                                        .tracking(0.8)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.systemGray5))
                                .foregroundColor(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        }
                        .slideUpAppear(delay: 0.6)
                    }
                    .padding()
                }
            }
            .navigationTitle("RESULT")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .onAppear {
                editedName = analysis.name
                editedCalories = "\(analysis.calories)"
                editedProtein = String(format: "%.0f", analysis.protein)
                editedCarbs = String(format: "%.0f", analysis.carbs)
                editedFat = String(format: "%.0f", analysis.fat)
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Editable Nutrition Card
    private var editableNutritionCard: some View {
        VStack(spacing: 14) {
            GymSectionHeader("Edit Nutrition", accent: Color(hex: "FF6B35"))

            editableRow(label: "Calories", text: $editedCalories, unit: "kcal", color: Color(hex: "FF6B35"))
            dividerLine
            editableRow(label: "Protein", text: $editedProtein, unit: "g", color: AppTheme.proteinColor)
            dividerLine
            editableRow(label: "Carbs", text: $editedCarbs, unit: "g", color: AppTheme.carbsColor)
            dividerLine
            editableRow(label: "Fat", text: $editedFat, unit: "g", color: AppTheme.fatColor)
        }
        .elevatedCard()
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(Color(.separator).opacity(0.3))
            .frame(height: 1)
    }

    private func editableRow(label: String, text: Binding<String>, unit: String, color: Color) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 4, height: 20)
            Text(label.uppercased())
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(0.5)
            Spacer()
            HStack(spacing: 4) {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(color)
                    .frame(width: 70)
                Text(unit)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    // MARK: - Daily Preview Card
    private var dailyPreviewCard: some View {
        VStack(spacing: 16) {
            GymSectionHeader("After Adding This Meal", accent: Color(hex: "FF6B35"))

            HStack(spacing: 16) {
                // Calorie progress
                VStack(spacing: 6) {
                    ZStack {
                        AnimatedRing(
                            progress: newCalorieProgress, lineWidth: 7, size: 64,
                            gradient: newCalorieProgress >= 1.0 ? AppTheme.carbsColors : AppTheme.calorieColors,
                            showGlow: false
                        )
                        Text("\(Int(newCalorieProgress * 100))%")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                    }
                    Text("\(newCalorieTotal)/\(store.goals.calorieTarget)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                    Text("CALORIES")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .tracking(0.5)
                        .foregroundColor(.secondary)
                }

                // Protein progress
                VStack(spacing: 6) {
                    let protProgress = min(newProteinTotal / store.goals.proteinTarget, 1.0)
                    ZStack {
                        AnimatedRing(
                            progress: protProgress, lineWidth: 7, size: 64,
                            gradient: protProgress >= 1.0 ? AppTheme.carbsColors : AppTheme.proteinColors,
                            glowColor: AppTheme.proteinColor, showGlow: false
                        )
                        Text("\(Int(protProgress * 100))%")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                    }
                    Text("\(Int(newProteinTotal))/\(Int(store.goals.proteinTarget))")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                    Text("PROTEIN")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .tracking(0.5)
                        .foregroundColor(.secondary)
                }

                // Remaining
                VStack(spacing: 6) {
                    let remainCal = max(0, store.goals.calorieTarget - newCalorieTotal)
                    let remainProt = max(0, store.goals.proteinTarget - newProteinTotal)

                    if remainCal > 0 {
                        Text("\(remainCal)")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(AppTheme.heroGradient)
                        Text("kcal left")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                        Text("\(Int(remainProt))g prot left")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.proteinColor)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(AppTheme.carbsColor)
                        Text("GOAL DONE!")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(0.5)
                            .foregroundColor(AppTheme.carbsColor)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            VStack(spacing: 8) {
                miniMacroBar(label: "Calories", current: Double(newCalorieTotal), target: Double(store.goals.calorieTarget), color: Color(hex: "FF6B35"))
                miniMacroBar(label: "Protein", current: newProteinTotal, target: store.goals.proteinTarget, color: AppTheme.proteinColor)
                miniMacroBar(label: "Carbs", current: newCarbsTotal, target: store.goals.carbsTarget, color: AppTheme.carbsColor)
                miniMacroBar(label: "Fat", current: newFatTotal, target: store.goals.fatTarget, color: AppTheme.fatColor)
            }
        }
        .elevatedCard()
    }

    private func miniMacroBar(label: String, current: Double, target: Double, color: Color) -> some View {
        let progress = target > 0 ? min(current / target, 1.0) : 0
        return HStack(spacing: 8) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(0.5)
                .foregroundColor(.secondary)
                .frame(width: 55, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(color.opacity(0.1)).frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(progress >= 1.0 ? AppTheme.carbsColor : color)
                        .frame(width: geo.size.width * progress, height: 6)
                }
            }
            .frame(height: 6)
            Text("\(Int(current))/\(Int(target))")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.secondary)
                .frame(width: 55, alignment: .trailing)
        }
    }
}

// MARK: - Macro Result Card
struct MacroResultCard: View {
    let name: String
    let value: Double
    let gradient: [Color]
    var icon: String = ""
    let unit: String

    var body: some View {
        VStack(spacing: 10) {
            Text(String(format: "%.1f", value))
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))

            Text(unit)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.secondary)

            Text(name)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(gradient.first?.opacity(0.06) ?? Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(gradient.first?.opacity(0.15) ?? Color.clear, lineWidth: 1)
        )
    }
}
