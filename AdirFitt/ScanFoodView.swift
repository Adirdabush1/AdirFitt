import SwiftUI

// MARK: - Portion Sizes
enum PortionSize: String, CaseIterable {
    case none = "Not selected"
    case tablespoon = "Tablespoon (15g)"
    case handful = "Handful (~30g)"
    case halfCup = "Half cup (~120g)"
    case cup = "Cup (~240g)"
    case smallPlate = "Small plate (~200g)"
    case mediumPlate = "Medium plate (~350g)"
    case largePlate = "Large plate (~500g)"
    case smallBowl = "Small bowl (~250g)"
    case largeBowl = "Large bowl (~400g)"
    case slice = "1 Slice"
    case piece = "1 Piece"

    var estimatedGrams: Int? {
        switch self {
        case .none: return nil
        case .tablespoon: return 15
        case .handful: return 30
        case .halfCup: return 120
        case .cup: return 240
        case .smallPlate: return 200
        case .mediumPlate: return 350
        case .largePlate: return 500
        case .smallBowl: return 250
        case .largeBowl: return 400
        case .slice: return nil
        case .piece: return nil
        }
    }

    var descriptionForAI: String {
        switch self {
        case .none: return ""
        case .slice: return "1 slice"
        case .piece: return "1 piece"
        default: return rawValue
        }
    }

    var icon: String {
        switch self {
        case .none: return ""
        case .tablespoon: return "spoon"
        case .handful: return "hand.raised.fill"
        case .halfCup, .cup: return "cup.and.saucer.fill"
        case .smallPlate, .mediumPlate, .largePlate: return "circle.fill"
        case .smallBowl, .largeBowl: return "oval.fill"
        case .slice: return "triangle.fill"
        case .piece: return "square.fill"
        }
    }
}

// MARK: - Weight Input Mode
enum WeightInputMode: String, CaseIterable {
    case manual = "Manual"
    case portion = "Portion"
    case calories = "Calories"
    case scale = "Scale"

    var icon: String {
        switch self {
        case .manual: return "number"
        case .portion: return "hand.thumbsup.fill"
        case .calories: return "flame.fill"
        case .scale: return "scalemass.fill"
        }
    }
}

struct ScanFoodView: View {
    @EnvironmentObject private var store: FoodStore
    @StateObject private var scaleService = BluetoothScaleService()
    @State private var selectedImage: UIImage?
    @State private var showCamera = false
    @State private var showGallery = false
    @State private var weightText = ""
    @State private var selectedPortion: PortionSize = .none
    @State private var weightInputMode: WeightInputMode = .portion
    @State private var caloriesText = ""
    @State private var isAnalyzing = false
    @State private var analysis: AIFoodAnalysis?
    @State private var errorMessage: String?
    @State private var showResult = false
    @State private var showScaleList = false
    @State private var imageAppeared = false
    @State private var wavePhase: Double = 0

    private var currentWeightDescription: String? {
        switch weightInputMode {
        case .manual:
            if let w = Double(weightText), w > 0 { return "\(Int(w)) grams" }
            return nil
        case .portion:
            if selectedPortion != .none { return selectedPortion.descriptionForAI }
            return nil
        case .calories:
            if let c = Int(caloriesText), c > 0 { return "approximately \(c) calories total" }
            return nil
        case .scale:
            if scaleService.weightGrams > 0 { return "\(Int(scaleService.weightGrams)) grams (measured by scale)" }
            return nil
        }
    }

    private var currentWeightGrams: Double? {
        switch weightInputMode {
        case .manual: return Double(weightText)
        case .portion:
            if let g = selectedPortion.estimatedGrams { return Double(g) }
            return nil
        case .calories: return nil
        case .scale: return scaleService.weightGrams > 0 ? scaleService.weightGrams : nil
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                // Flowing wave at top
                VStack {
                    FlowingWaveShape(phase: wavePhase, amplitude: 20, frequency: 3)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "FF6B35").opacity(0.08), Color(hex: "FF4500").opacity(0.03)],
                                startPoint: .top, endPoint: .bottom
                            )
                        )
                        .frame(height: 120)
                        .offset(y: -20)
                    Spacer()
                }
                .ignoresSafeArea()
                .onAppear {
                    withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                        wavePhase = .pi * 2
                    }
                }

                ScrollView {
                    VStack(spacing: 24) {
                        imageSection.slideUpAppear(delay: 0)
                        captureButtons.slideUpAppear(delay: 0.1)
                        weightSection.slideUpAppear(delay: 0.15)
                        if selectedImage != nil {
                            analyzeButton.slideUpAppear(delay: 0.2)
                        }
                        if let error = errorMessage { errorView(error) }

                        // Quick result preview after analysis
                        if let result = analysis {
                            quickResultCard(result).slideUpAppear(delay: 0.1)
                        }

                        Color.clear.frame(height: 80)
                    }
                    .padding()
                }
            }
            .navigationTitle("SCAN FOOD")
            .sheet(isPresented: $showCamera) { ImagePicker(image: $selectedImage, sourceType: .camera) }
            .sheet(isPresented: $showGallery) { ImagePicker(image: $selectedImage, sourceType: .photoLibrary) }
            .sheet(isPresented: $showResult) {
                if let analysis = analysis {
                    FoodResultView(analysis: analysis, image: selectedImage) { editedAnalysis in addToLog(editedAnalysis) }
                        .environmentObject(store)
                }
            }
            .sheet(isPresented: $showScaleList) { ScaleListView(scaleService: scaleService) }
            .onChange(of: selectedImage) { _ in
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { imageAppeared = true }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Image Section
    private var imageSection: some View {
        Group {
            if let image = selectedImage {
                ZStack(alignment: .bottomTrailing) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 280)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .overlay(
                            LinearGradient(colors: [.clear, .clear, .black.opacity(0.4)], startPoint: .top, endPoint: .bottom)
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
                        .scaleEffect(imageAppeared ? 1.0 : 0.85)
                        .opacity(imageAppeared ? 1.0 : 0)

                    HStack(spacing: 6) {
                        Circle().fill(Color(hex: "43E97B")).frame(width: 8, height: 8)
                        Text("READY")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(16)
                }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(
                            LinearGradient(colors: [Color(hex: "FF6B35").opacity(0.06), Color(hex: "FF4500").opacity(0.02)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(height: 240)
                        .overlay(
                            RoundedRectangle(cornerRadius: 28)
                                .strokeBorder(
                                    LinearGradient(colors: [Color(hex: "FF6B35").opacity(0.3), Color(hex: "FF6B35").opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    style: StrokeStyle(lineWidth: 2, dash: [12, 8])
                                )
                        )

                    VStack(spacing: 16) {
                        ZStack {
                            Circle().fill(Color(hex: "FF6B35").opacity(0.1)).frame(width: 90, height: 90)
                            Circle().fill(Color(hex: "FF6B35").opacity(0.05)).frame(width: 110, height: 110)
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 40, weight: .medium))
                                .foregroundStyle(AppTheme.heroGradient)
                        }
                        .breathingGlow(color: Color(hex: "FF6B35"), radius: 16)

                        VStack(spacing: 6) {
                            Text("SNAP YOUR MEAL")
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                .tracking(1.2)
                            Text("Take a photo or pick from gallery")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Capture Buttons
    private var captureButtons: some View {
        HStack(spacing: 14) {
            Button { showCamera = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "camera.fill").font(.system(size: 18, weight: .bold))
                    Text("Camera").font(.system(size: 15, weight: .heavy, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(AppTheme.heroGradient)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: Color(hex: "FF6B35").opacity(0.35), radius: 12, x: 0, y: 6)
            }

            Button { showGallery = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "photo.fill").font(.system(size: 18, weight: .bold))
                    Text("Gallery").font(.system(size: 15, weight: .heavy, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(AppTheme.darkGradient)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: Color(hex: "1A1A2E").opacity(0.2), radius: 12, x: 0, y: 6)
            }
        }
    }

    // MARK: - Weight Section
    private var weightSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            GymSectionHeader("How Much Food?", subtitle: "Select your measurement method")

            HStack(spacing: 6) {
                ForEach(WeightInputMode.allCases, id: \.self) { mode in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { weightInputMode = mode }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: mode.icon).font(.system(size: 14, weight: .bold))
                            Text(mode.rawValue.uppercased())
                                .font(.system(size: 9, weight: .heavy, design: .rounded))
                                .tracking(0.5)
                        }
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .background(weightInputMode == mode ? AnyShapeStyle(AppTheme.heroGradient) : AnyShapeStyle(Color(.systemGray6)))
                        .foregroundColor(weightInputMode == mode ? .white : .secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: weightInputMode == mode ? Color(hex: "FF6B35").opacity(0.25) : .clear, radius: 8, x: 0, y: 4)
                    }
                }
            }

            switch weightInputMode {
            case .manual: manualWeightInput
            case .portion: portionSizeInput
            case .calories: manualCaloriesInput
            case .scale: scaleInput
            }
        }
        .elevatedCard()
    }

    private var manualWeightInput: some View {
        HStack(spacing: 12) {
            HStack {
                Image(systemName: "number").foregroundStyle(AppTheme.heroGradient).font(.system(size: 16, weight: .bold))
                TextField("Enter weight", text: $weightText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .padding(14)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            Text("g").font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(.secondary)
        }
    }

    private var manualCaloriesInput: some View {
        HStack(spacing: 12) {
            HStack {
                Image(systemName: "flame.fill").foregroundStyle(AppTheme.heroGradient).font(.system(size: 16, weight: .bold))
                TextField("Enter calories", text: $caloriesText)
                    .keyboardType(.numberPad)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .padding(14)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            Text("kcal").font(.system(size: 14, weight: .heavy, design: .rounded)).foregroundColor(.secondary)
        }
    }

    private var portionSizeInput: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(PortionSize.allCases.filter { $0 != .none }, id: \.self) { portion in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selectedPortion = portion }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        Text(portion.rawValue)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.vertical, 14).padding(.horizontal, 8)
                            .frame(maxWidth: .infinity)
                            .background(selectedPortion == portion ? AnyShapeStyle(AppTheme.heroGradient) : AnyShapeStyle(Color(.systemGray6)))
                            .foregroundColor(selectedPortion == portion ? .white : .primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .shadow(color: selectedPortion == portion ? Color(hex: "FF6B35").opacity(0.2) : .clear, radius: 6, x: 0, y: 3)
                    }
                }
            }
            if selectedPortion != .none, let grams = selectedPortion.estimatedGrams {
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: "FF6B35")).frame(width: 6, height: 6)
                    Text("~ \(grams)g estimated").font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .foregroundColor(Color(hex: "FF6B35"))
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private var scaleInput: some View {
        VStack(spacing: 12) {
            if scaleService.isConnected {
                VStack(spacing: 12) {
                    HStack {
                        HStack(spacing: 6) {
                            Circle().fill(Color(hex: "43E97B")).frame(width: 8, height: 8)
                            Text(scaleService.statusMessage)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(hex: "43E97B"))
                        }
                        Spacer()
                        Button("Disconnect") { scaleService.disconnect() }
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(hex: "F5515F"))
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", scaleService.weightGrams))
                            .font(.system(size: 52, weight: .heavy, design: .rounded))
                            .foregroundStyle(AppTheme.heroGradient)
                        Text("g").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 20)
                    .background(Color(hex: "FF6B35").opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                    if scaleService.isStable {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill").font(.system(size: 14))
                            Text("STABLE").font(.system(size: 12, weight: .heavy, design: .rounded)).tracking(0.8)
                        }
                        .foregroundColor(Color(hex: "43E97B"))
                    }
                }
            } else {
                VStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Color(hex: "00D2FF").opacity(0.06)).frame(width: 80, height: 80)
                        Image(systemName: "scalemass.fill").font(.system(size: 32, weight: .medium)).foregroundStyle(AppTheme.proteinGradient)
                    }
                    .breathingGlow(color: Color(hex: "00D2FF"), radius: 10)

                    Text(scaleService.statusMessage).font(.system(size: 13, weight: .medium)).foregroundColor(.secondary)

                    if scaleService.isScanning {
                        ProgressView().tint(Color(hex: "00D2FF"))
                        if !scaleService.discoveredScales.isEmpty {
                            Button("Show found scales (\(scaleService.discoveredScales.count))") { showScaleList = true }
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(hex: "00D2FF"))
                        }
                    } else {
                        Button {
                            scaleService.startScanning()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                                Text("SEARCH FOR SCALE").tracking(0.8)
                            }
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .padding(.horizontal, 24).padding(.vertical, 14)
                            .background(AppTheme.proteinGradient)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: Color(hex: "00D2FF").opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                    }
                    Text("Place food on your Bluetooth kitchen scale")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color(.tertiaryLabel))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
            }
        }
    }

    // MARK: - Analyze Button
    private var analyzeButton: some View {
        Button {
            Task { await analyzeFood() }
        } label: {
            HStack(spacing: 12) {
                if isAnalyzing {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "bolt.fill").font(.system(size: 20, weight: .bold))
                }
                Text(isAnalyzing ? "ANALYZING..." : "ANALYZE FOOD")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .tracking(1)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 20)
            .background(isAnalyzing
                ? LinearGradient(colors: [Color(.systemGray3), Color(.systemGray4)], startPoint: .leading, endPoint: .trailing)
                : AppTheme.heroGradient
            )
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: isAnalyzing ? .clear : Color(hex: "FF6B35").opacity(0.45), radius: 16, x: 0, y: 8)
        }
        .disabled(isAnalyzing)
        .scaleEffect(isAnalyzing ? 0.97 : 1.0)
        .animation(.spring(response: 0.3), value: isAnalyzing)
    }

    private func errorView(_ error: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 18)).foregroundColor(Color(hex: "F5515F"))
            Text(error).font(.system(size: 13, weight: .medium)).foregroundColor(Color(hex: "F5515F"))
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: "F5515F").opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: "F5515F").opacity(0.2), lineWidth: 1))
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Quick Result Card
    private func quickResultCard(_ result: AIFoodAnalysis) -> some View {
        VStack(spacing: 16) {
            // Food name
            HStack {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: "FF6B35"))
                    .frame(width: 4, height: 22)
                Text(result.name.uppercased())
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                Spacer()
            }

            // Calories + Protein hero row
            HStack(spacing: 0) {
                // Calories
                VStack(spacing: 4) {
                    Text("\(result.calories)")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(Color(hex: "FF6B35"))
                    Text("KCAL")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)

                // Divider
                Rectangle()
                    .fill(Color(.separator).opacity(0.3))
                    .frame(width: 1, height: 50)

                // Protein
                VStack(spacing: 4) {
                    Text(String(format: "%.0f", result.protein))
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.proteinColor)
                    Text("PROTEIN")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 12)
            .background(Color(.systemGray6).opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            // Carbs + Fat row
            HStack(spacing: 12) {
                macroChip(label: "CARBS", value: result.carbs, color: AppTheme.carbsColor)
                macroChip(label: "FAT", value: result.fat, color: AppTheme.fatColor)
            }

            // Serving description
            if !result.servingDescription.isEmpty {
                Text(result.servingDescription)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // View full details / Add to log
            HStack(spacing: 12) {
                Button {
                    showResult = true
                } label: {
                    Text("FULL DETAILS")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .tracking(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    addToLog(analysis!)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                        Text("ADD")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppTheme.heroGradient)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Color(hex: "FF6B35").opacity(0.3), radius: 8, x: 0, y: 4)
                }
            }
        }
        .elevatedCard()
    }

    private func macroChip(label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 3, height: 18)
            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundColor(.secondary)
            Spacer()
            Text(String(format: "%.0fg", value))
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(color)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(color.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Actions
    private func analyzeFood() async {
        guard let image = selectedImage else { return }
        isAnalyzing = true
        errorMessage = nil
        do {
            let result = try await AIService.analyzeFood(image: image, weightGrams: currentWeightGrams, portionDescription: currentWeightDescription)
            analysis = result
            showResult = true
        } catch {
            errorMessage = error.localizedDescription
        }
        isAnalyzing = false
    }

    private func addToLog(_ result: AIFoodAnalysis) {
        let item = FoodItem(
            name: result.name, calories: result.calories, protein: result.protein,
            carbs: result.carbs, fat: result.fat, weightGrams: currentWeightGrams,
            imageData: selectedImage?.jpegData(compressionQuality: 0.5)
        )
        store.add(item)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        selectedImage = nil; weightText = ""; selectedPortion = .none
        analysis = nil; showResult = false; imageAppeared = false
    }
}

// MARK: - Scale List View
struct ScaleListView: View {
    @ObservedObject var scaleService: BluetoothScaleService
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        NavigationView {
            List {
                if scaleService.discoveredScales.isEmpty {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Searching for scales...").font(.system(size: 15, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                    }.padding(.vertical, 4)
                } else {
                    ForEach(scaleService.discoveredScales, id: \.identifier) { peripheral in
                        Button {
                            scaleService.connect(to: peripheral)
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Color(hex: "00D2FF").opacity(0.1)).frame(width: 44, height: 44)
                                    Image(systemName: "scalemass.fill").font(.system(size: 18)).foregroundColor(Color(hex: "00D2FF"))
                                }
                                Text(peripheral.name ?? "Unknown Scale").font(.system(size: 15, weight: .semibold, design: .rounded))
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Scale")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let sourceType: UIImagePickerController.SourceType
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.image = image }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
