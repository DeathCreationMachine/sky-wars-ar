import SwiftUI
import SkyWarsCore

struct SquadLobbyView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var session: MultipeerSession
    @State private var joinCode = ""
    @State private var format: SquadFormat = .freeForAll
    @State private var evenFooting = true

    init(model: AppModel) {
        self.model = model
        self.session = model.squad
        _evenFooting = State(initialValue: model.profile.evenFootingPreferred)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("SQUAD TAG")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Spacer()
                GhostButton(title: "BACK") {
                    session.stop()
                    model.go(.home)
                }
            }

            Text(session.status.uppercased())
                .font(Theme.readout)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 8) {
                GhostButton(title: format == .freeForAll ? "FFA 2-4" : "TEAMS 3V3") {
                    format = format == .freeForAll ? .teams : .freeForAll
                }
                GhostButton(title: evenFooting ? "EVEN FOOTING ON" : "EVEN FOOTING OFF") {
                    evenFooting.toggle()
                    model.profile.evenFootingPreferred = evenFooting
                    model.persist()
                }
            }

            HStack(spacing: 8) {
                TacticalButton(title: "HOST") {
                    session.host(format: format, evenFooting: evenFooting)
                }
                TacticalButton(title: "SCAN", fill: Theme.surfaceRaised, ink: Theme.text) {
                    session.browseNearby()
                }
            }

            HStack(spacing: 8) {
                TextField("CODE", text: $joinCode)
                    .font(Theme.readoutLarge)
                    .foregroundStyle(Theme.text)
                    .padding(10)
                    .background(Theme.surface)
                    .hairline()
                    .textInputAutocapitalization(.characters)
                    .onChange(of: joinCode) { _, value in
                        joinCode = SquadCode.normalize(value)
                    }
                TacticalButton(title: "JOIN", enabled: SquadCode.isValid(joinCode)) {
                    session.join(code: joinCode)
                }
                .frame(width: 120)
            }

            if session.isHost {
                Text("SQUAD CODE  \(session.snapshot.config.squadCode)")
                    .font(Theme.readoutLarge)
                    .foregroundStyle(Theme.accent)
            }

            if !session.nearbyCodes.isEmpty {
                Text("NEARBY  \(session.nearbyCodes.joined(separator: "  "))")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("ROSTER  \(session.snapshot.players.count)/\(session.snapshot.config.maximumPlayers)")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
                ForEach(session.snapshot.players) { player in
                    HStack {
                        Text(player.displayName.uppercased())
                            .font(Theme.readout)
                            .foregroundStyle(Theme.text)
                        Spacer()
                        Text(player.team == .none ? "SOLO" : player.team.rawValue.uppercased())
                            .font(Theme.micro)
                            .foregroundStyle(Theme.muted)
                    }
                    .padding(8)
                    .hairline()
                }
            }

            HStack(spacing: 8) {
                if session.isHost {
                    TacticalButton(title: "START MATCH") { session.startMatch() }
                }
                GhostButton(title: "DEBUG OPPONENT") { session.debugFillOpponent() }
                if session.snapshot.phase == .countdown || session.snapshot.phase == .active || session.snapshot.phase == .suddenDeath {
                    TacticalButton(title: "ENTER ARENA") { model.go(.squad) }
                }
            }

            if session.snapshot.phase == .countdown {
                Text("COUNTDOWN \(session.snapshot.countdownRemaining)")
                    .font(Theme.readoutLarge)
                    .foregroundStyle(Theme.accent)
            }

            Spacer()
            Text("VISION LOCKS STAY ON DEVICE. HIT PACKETS CARRY DAMAGE ONLY.")
                .font(Theme.micro)
                .foregroundStyle(Theme.muted)
        }
        .padding(20)
        .background(Theme.bg)
        .onChange(of: session.snapshot.phase) { _, phase in
            if phase == .active || phase == .countdown {
                model.go(.squad)
            }
            if phase == .result {
                finish()
            }
        }
    }

    private func finish() {
        let me = session.snapshot.players.first { $0.id == session.localPlayerID }
        let card = TagCard(
            matchID: session.snapshot.config.squadCode,
            mode: format == .teams ? .squadTeams : .squadFFA,
            localPlayerID: session.localPlayerID,
            kills: me?.kills ?? 0,
            deaths: me?.deaths ?? 0,
            tags: me?.tags ?? 0,
            shotsFired: 0,
            shotsHit: 0,
            wavesCleared: 0,
            score: (me?.kills ?? 0) * 100,
            events: [],
            winnerIDs: session.snapshot.winnerIDs,
            evenFooting: evenFooting
        )
        session.stop()
        model.finishSquad(card: card, credits: GameTuning.creditsPerSquadMatch)
    }
}
