import SwiftUI

struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Group {
            switch model.screen {
            case .home:
                HomeView(model: model)
            case .armory:
                ArmoryView(model: model)
            case .solo:
                SoloGameView(model: model)
            case .lobby:
                SquadLobbyView(model: model)
            case .squad:
                SquadGameView(model: model)
            case .result:
                ResultView(model: model)
            case .safety:
                SafetySettingsView(model: model)
            case .store:
                StoreView(model: model)
            case .supply:
                SupplyDropView(model: model)
            }
        }
        .preferredColorScheme(.dark)
    }
}
