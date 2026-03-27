import SwiftUI

// MARK: - Tab Enum
enum AppTab: Int, CaseIterable {
    case scan, log, settings

    var title: String {
        switch self {
        case .scan: return "SCAN"
        case .log: return "LOG"
        case .settings: return "SETTINGS"
        }
    }

    var icon: String {
        switch self {
        case .scan: return "camera.fill"
        case .log: return "chart.bar.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .scan
    @State private var tabBarVisible = true

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tab content
            Group {
                switch selectedTab {
                case .scan:
                    ScanFoodView()
                case .log:
                    DailyLogView(selectedTab: $selectedTab)
                case .settings:
                    SettingsView(selectedTab: $selectedTab)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Gym-style Tab Bar
            GymTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(.keyboard)
    }
}

// MARK: - Gym Tab Bar
struct GymTabBar: View {
    @Binding var selectedTab: AppTab
    @Namespace private var tabAnimation

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabButton(for: tab)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 28)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.15), .clear, .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: -5)
        )
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private func tabButton(for tab: AppTab) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                selectedTab = tab
            }
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    if selectedTab == tab {
                        Capsule()
                            .fill(AppTheme.heroGradient)
                            .frame(width: 58, height: 34)
                            .matchedGeometryEffect(id: "tabHighlight", in: tabAnimation)
                            .shadow(color: Color(hex: "FF6B35").opacity(0.4), radius: 8, x: 0, y: 2)
                    }

                    Image(systemName: tab.icon)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(selectedTab == tab ? .white : .secondary)
                        .frame(width: 58, height: 34)
                }

                Text(tab.title)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(selectedTab == tab ? Color(hex: "FF6B35") : .secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
