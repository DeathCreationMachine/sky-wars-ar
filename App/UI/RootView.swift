import SwiftUI

struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack {
            switch model.route {
            case .tabs(let tab):
                ZStack {
                    SciFiBackdrop()
                    VStack(spacing: 0) {
                        Group {
                            switch tab {
                            case .home:
                                HomeView(model: model)
                            case .armory:
                                ArmoryView(model: model)
                            case .squad:
                                SquadTagView(model: model)
                            case .profile:
                                ProfileView(model: model)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        BottomTabBar(selectedTab: model.selectedTab) { newTab in
                            model.openTab(newTab)
                        }
                    }
                }
            case .combat(let mode, let initialBossWave):
                CombatScreenView(model: model, mode: mode, initialBossWave: initialBossWave)
            case .victory:
                VictoryView(model: model)
            }

            if let toast = model.toastMessage {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(SkyTheme.navyPanel.opacity(0.95)))
                        .overlay(Capsule().strokeBorder(SkyTheme.cyan, lineWidth: 1.2))
                        .padding(.bottom, 64)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $model.showSettings) {
            SettingsView(model: model)
        }
    }
}

struct BottomTabBar: View {
    let selectedTab: MainTab
    let onSelect: (MainTab) -> Void

    var body: some View {
        HStack(spacing: 10) {
            ForEach(MainTab.allCases) { tab in
                let active = tab == selectedTab
                Button {
                    onSelect(tab)
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 14, weight: .bold))
                        Text(tab.rawValue.uppercased())
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                    }
                    .foregroundStyle(active ? SkyTheme.navyDeep : SkyTheme.textSecondary)
                    .padding(.horizontal, 18)
                    .frame(height: 36)
                    .background(
                        Capsule(style: .continuous)
                            .fill(active ? SkyTheme.cyan : Color.white.opacity(0.06))
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(active ? SkyTheme.cyanBright : Color.white.opacity(0.12), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab-\(tab.rawValue.lowercased())")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(
            Rectangle()
                .fill(SkyTheme.navyDeep.opacity(0.88))
                .overlay(alignment: .top) {
                    Rectangle().fill(SkyTheme.cyan.opacity(0.22)).frame(height: 1)
                }
        )
    }
}
