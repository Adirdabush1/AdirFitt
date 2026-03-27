import SwiftUI

// MARK: - App Theme — Gym / Fitness Aesthetic
enum AppTheme {
    // MARK: Primary Colors — Dark & Bold
    static let accent = Color(hex: "FF6B35")
    static let accentGradient = LinearGradient(
        colors: [Color(hex: "FF6B35"), Color(hex: "FF4500")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let heroGradient = LinearGradient(
        colors: [Color(hex: "FF6B35"), Color(hex: "E84118"), Color(hex: "C23616")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let darkGradient = LinearGradient(
        colors: [Color(hex: "1A1A2E"), Color(hex: "16213E")],
        startPoint: .top,
        endPoint: .bottom
    )
    static let warmGradient = LinearGradient(
        colors: [Color(hex: "FF9A56"), Color(hex: "FF6B35")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: Macro Colors
    static let proteinColor = Color(hex: "00D2FF")
    static let proteinGradient = LinearGradient(
        colors: [Color(hex: "00D2FF"), Color(hex: "0090FF")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let carbsColor = Color(hex: "43E97B")
    static let carbsGradient = LinearGradient(
        colors: [Color(hex: "43E97B"), Color(hex: "38F9D7")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let fatColor = Color(hex: "F5515F")
    static let fatGradient = LinearGradient(
        colors: [Color(hex: "F5515F"), Color(hex: "A1051D")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let calorieColors: [Color] = [Color(hex: "FF6B35"), Color(hex: "FF4500")]
    static let proteinColors: [Color] = [Color(hex: "00D2FF"), Color(hex: "0090FF")]
    static let carbsColors: [Color] = [Color(hex: "43E97B"), Color(hex: "38F9D7")]
    static let fatColors: [Color] = [Color(hex: "F5515F"), Color(hex: "A1051D")]

    static let cardBackground = Color(.systemBackground)
    static let subtleBackground = Color(.systemGray6)

    // MARK: Spacing
    static let cardPadding: CGFloat = 20
    static let cardCornerRadius: CGFloat = 24
    static let smallCornerRadius: CGFloat = 14
}

// MARK: - Hex Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Glass Card Modifier (Gym Style)
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.cardCornerRadius

    func body(content: Content) -> some View {
        content
            .padding(AppTheme.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.1), radius: 16, x: 0, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.15), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}

// MARK: - Elevated Card Modifier
struct ElevatedCard: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.cardCornerRadius

    func body(content: Content) -> some View {
        content
            .padding(AppTheme.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(AppTheme.cardBackground)
                    .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color(.separator).opacity(0.15), lineWidth: 1)
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = AppTheme.cardCornerRadius) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }

    func elevatedCard(cornerRadius: CGFloat = AppTheme.cardCornerRadius) -> some View {
        modifier(ElevatedCard(cornerRadius: cornerRadius))
    }
}

// MARK: - Animated Gradient Ring (Thick Gym Style)
struct AnimatedRing: View {
    let progress: Double
    let lineWidth: CGFloat
    let size: CGFloat
    let gradient: [Color]
    var glowColor: Color = .orange
    var showGlow: Bool = true

    @State private var animatedProgress: Double = 0
    @State private var rotation: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(glowColor.opacity(0.08), lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: gradient + [gradient.first ?? .orange]),
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .shadow(color: (gradient.first ?? .orange).opacity(0.4), radius: lineWidth / 2, x: 0, y: 0)

            if showGlow && animatedProgress > 0.05 {
                Circle()
                    .fill(gradient.last ?? .orange)
                    .frame(width: lineWidth + 6, height: lineWidth + 6)
                    .blur(radius: 6)
                    .offset(y: -size / 2)
                    .rotationEffect(.degrees(360 * animatedProgress - 90))
            }
        }
        .onAppear {
            withAnimation(.spring(response: 1.2, dampingFraction: 0.75)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { newValue in
            withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) {
                animatedProgress = newValue
            }
        }
    }
}

// MARK: - Shimmer Effect
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [
                            .clear,
                            .white.opacity(0.3),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.6)
                    .offset(x: -geo.size.width * 0.3 + geo.size.width * 1.6 * phase)
                    .onAppear {
                        withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) {
                            phase = 1
                        }
                    }
                }
            )
            .mask(content)
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

// MARK: - Confetti System
struct ConfettiView: View {
    @State private var particles: [ConfettiParticle] = []
    @State private var isActive = false

    let colors: [Color] = [
        Color(hex: "FF6B35"), Color(hex: "00D2FF"), Color(hex: "43E97B"),
        Color(hex: "F5515F"), Color(hex: "FFD700"), Color(hex: "FF4500")
    ]

    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                RoundedRectangle(cornerRadius: 2)
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size * 1.5)
                    .offset(x: particle.x, y: isActive ? particle.finalY : particle.startY)
                    .rotationEffect(.degrees(isActive ? particle.rotation : 0))
                    .opacity(isActive ? 0 : 1)
            }
        }
        .onAppear {
            particles = (0..<60).map { _ in
                ConfettiParticle(
                    color: colors.randomElement() ?? .orange,
                    size: CGFloat.random(in: 4...10),
                    x: CGFloat.random(in: -200...200),
                    startY: CGFloat.random(in: -80...0),
                    finalY: CGFloat.random(in: 400...700),
                    rotation: Double.random(in: 360...1440)
                )
            }
            withAnimation(.easeOut(duration: 3.0)) {
                isActive = true
            }
        }
        .allowsHitTesting(false)
    }
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let color: Color
    let size: CGFloat
    let x: CGFloat
    let startY: CGFloat
    let finalY: CGFloat
    let rotation: Double
}

// MARK: - Pulse Animation
struct PulseModifier: ViewModifier {
    @State private var isPulsing = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPulsing ? 1.06 : 1.0)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    isPulsing = true
                }
            }
    }
}

extension View {
    func pulse() -> some View {
        modifier(PulseModifier())
    }
}

// MARK: - Gradient Button Style (Bold Gym Buttons)
struct GradientButtonStyle: ButtonStyle {
    let gradient: LinearGradient
    var cornerRadius: CGFloat = AppTheme.smallCornerRadius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(gradient)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(color: Color(hex: "FF6B35").opacity(0.3), radius: 12, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3), value: configuration.isPressed)
    }
}

// MARK: - Animated Counter
struct AnimatedCounter: View {
    let value: Int
    let font: Font
    let color: Color

    @State private var displayedValue: Int = 0

    var body: some View {
        Text("\(displayedValue)")
            .font(font)
            .foregroundColor(color)
            .onAppear {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) {
                    displayedValue = value
                }
            }
            .onChange(of: value) { newValue in
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    displayedValue = newValue
                }
            }
    }
}

// MARK: - Bounce Appear Modifier
struct BounceAppear: ViewModifier {
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isVisible ? 1.0 : 0.5)
            .opacity(isVisible ? 1.0 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.65).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

extension View {
    func bounceAppear(delay: Double = 0) -> some View {
        modifier(BounceAppear(delay: delay))
    }
}

// MARK: - Slide Up Appear (Flowing)
struct SlideUpAppear: ViewModifier {
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .offset(y: isVisible ? 0 : 40)
            .opacity(isVisible ? 1.0 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.78).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

extension View {
    func slideUpAppear(delay: Double = 0) -> some View {
        modifier(SlideUpAppear(delay: delay))
    }
}

// MARK: - Breathing Glow Effect
struct BreathingGlow: ViewModifier {
    let color: Color
    let radius: CGFloat
    @State private var isGlowing = false

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(isGlowing ? 0.5 : 0.15), radius: isGlowing ? radius : radius / 3, x: 0, y: 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    isGlowing = true
                }
            }
    }
}

extension View {
    func breathingGlow(color: Color = .orange, radius: CGFloat = 12) -> some View {
        modifier(BreathingGlow(color: color, radius: radius))
    }
}

// MARK: - Flowing Wave Background
struct FlowingWaveShape: Shape {
    var phase: Double
    var amplitude: CGFloat
    var frequency: CGFloat

    var animatableData: Double {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))

        for x in stride(from: 0, through: rect.width, by: 2) {
            let relativeX = x / rect.width
            let y = rect.midY + sin((relativeX * .pi * frequency) + phase) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        return path
    }
}

// MARK: - Gym Section Header
struct GymSectionHeader: View {
    let title: String
    let subtitle: String?
    let accentColor: Color

    init(_ title: String, subtitle: String? = nil, accent: Color = Color(hex: "FF6B35")) {
        self.title = title
        self.subtitle = subtitle
        self.accentColor = accent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            colors: [accentColor, accentColor.opacity(0.5)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 4, height: 24)

                Text(title.uppercased())
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .tracking(1.5)
                    .foregroundColor(.primary)
            }

            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .padding(.leading, 12)
            }
        }
    }
}
