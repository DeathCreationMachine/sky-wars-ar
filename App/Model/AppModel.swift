import Combine
import Foundation
import SkyWarsCore

@MainActor
final class AppModel: ObservableObject {
    @Published var screen: AppScreen
    @Published var profile: PlayerProfile
    @Published var lastCard: TagCard?
    @Published var soloEndless = false
    @Published var statusLine = ""

    let store: ProfileStore
    let audio = AudioSynth()
    let haptics = HapticsService()
    let storeKit = StoreService()
    let squad: MultipeerSession

    init(store: ProfileStore = UserDefaultsProfileStore()) {
        self.store = store
        let loaded = store.load()
        self.profile = loaded
        self.squad = MultipeerSession(profile: loaded)
        if let requested = DebugLaunch.requestedScreen {
            self.screen = requested
            if requested == .result {
                self.lastCard = DebugLaunch.seedResultCard
            }
        } else {
            self.screen = .home
        }
        haptics.enabled = profile.safety.hapticsEnabled
    }

    var todayStamp: String { SupplyDrop.dayStamp(for: Date()) }

    var playedToday: Bool { profile.playedDayStamps.contains(todayStamp) }

    var canClaimSupply: Bool {
        SupplyDrop.canClaim(
            lastClaimDay: profile.lastSupplyClaimDay,
            today: todayStamp,
            playedToday: playedToday
        )
    }

    func persist() {
        store.save(profile)
        haptics.enabled = profile.safety.hapticsEnabled
    }

    func go(_ screen: AppScreen) {
        self.screen = screen
    }

    func selectWeapon(_ id: WeaponID) {
        profile.selectedWeapon = id
        persist()
    }

    func upgrade(_ track: UpgradeTrack) {
        if profile.applyUpgrade(weapon: profile.selectedWeapon, track: track) {
            persist()
            audio.play(.uiConfirm)
            haptics.tap(.light)
        } else {
            audio.play(.uiDeny)
        }
    }

    func finishSolo(run: SoloRunState, shotsFired: Int, shotsHit: Int) {
        profile.credits += run.creditsEarned
        profile.markPlayed(on: todayStamp)
        let card = TagCard(
            matchID: UUID().uuidString,
            mode: run.endless ? .soloEndless : .soloCampaign,
            localPlayerID: "local",
            kills: run.score / 10,
            deaths: run.isDefeated ? 1 : 0,
            tags: run.score / 10,
            shotsFired: shotsFired,
            shotsHit: shotsHit,
            wavesCleared: run.wave,
            score: run.score,
            events: [],
            winnerIDs: run.isDefeated ? [] : ["local"],
            evenFooting: false
        )
        profile.record(card: card)
        lastCard = card
        persist()
        screen = .result
    }

    func finishSquad(card: TagCard, credits: Int) {
        profile.credits += credits
        profile.markPlayed(on: todayStamp)
        profile.record(card: card)
        lastCard = card
        persist()
        screen = .result
    }

    func claimSupply() {
        guard canClaimSupply else { return }
        var rng = SystemRandomNumberGenerator()
        let drop = SupplyDrop.roll(dayStamp: todayStamp, using: &rng)
        if !profile.ownedCosmetics.contains(drop.item.id) {
            profile.ownedCosmetics.append(drop.item.id)
        }
        profile.lastSupplyClaimDay = todayStamp
        persist()
        statusLine = drop.item.name
        audio.play(.uiConfirm)
    }
}
