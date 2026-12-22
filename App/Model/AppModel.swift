import Combine
import Foundation
import SkyWarsCore

enum MainTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case armory = "Armory"
    case squad = "Squad"
    case profile = "Profile"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .armory: return "scope"
        case .squad: return "person.3.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

enum CombatLaunchMode: Equatable {
    case soloWaves
    case bossRush
    case squadPractice
    case squadMultipeer
}

enum AppRoute: Equatable {
    case tabs(MainTab)
    case combat(CombatLaunchMode, initialBossWave: Bool)
    case victory
}

struct MatchSummary: Equatable {
    let title: String
    let subtitle: String
    let didWin: Bool
    let waveReached: Int
    let dronesTagged: Int
    let crits: Int
    let accuracyPercent: Int
    let score: Int
    let creditsEarned: Int
    let xpEarned: Int
    let mode: CombatLaunchMode
}

enum LaunchModeArgs {
    static var args: [String] { ProcessInfo.processInfo.arguments }
    static var isUITesting: Bool { args.contains("-ui-testing") }
    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    static var initialRoute: AppRoute? {
        if args.contains("-screen-home") { return .tabs(.home) }
        if args.contains("-screen-armory") { return .tabs(.armory) }
        if args.contains("-screen-combat") { return .combat(.soloWaves, initialBossWave: false) }
        if args.contains("-screen-boss") { return .combat(.bossRush, initialBossWave: true) }
        if args.contains("-screen-squad") { return .tabs(.squad) }
        if args.contains("-screen-victory") { return .victory }
        return nil
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var route: AppRoute
    @Published var selectedTab: MainTab = .home
    @Published var profile: PlayerProfile
    @Published var unlockedWeapons: Set<WeaponID>
    @Published var unlockedFinishes: Set<String>
    @Published var equippedFinishID: String
    @Published var shieldLevel: Int
    @Published var xp: Int
    @Published var lastSummary: MatchSummary?
    @Published var showSettings = false
    @Published var toastMessage: String?

    let store: ProfileStore
    let audio = AudioManager()
    let haptics = HapticsService()
    let squad: MultipeerSession

    private let defaults = UserDefaults.standard
    private let keyUnlockedWeapons = "skywars.unlockedWeapons.v2"
    private let keyUnlockedFinishes = "skywars.unlockedFinishes.v2"
    private let keyFinish = "skywars.equippedFinish.v2"
    private let keyShieldLevel = "skywars.shieldLevel.v2"
    private let keyXP = "skywars.xp.v2"

    init(store: ProfileStore = UserDefaultsProfileStore()) {
        self.store = store
        var loaded = store.load()

        let savedWeapons = (defaults.stringArray(forKey: keyUnlockedWeapons) ?? [])
            .compactMap(WeaponID.init(rawValue:))
        var weaponsSet = Set(savedWeapons)
        weaponsSet.insert(.pulseSidearm)

        let savedFinishes = Set(defaults.stringArray(forKey: keyUnlockedFinishes) ?? [])
        var finishesSet = savedFinishes
        finishesSet.insert("finish_arctic")
        finishesSet.insert("finish_obsidian")

        var loadedFinish = defaults.string(forKey: keyFinish) ?? "finish_arctic"
        var loadedShield = max(1, defaults.integer(forKey: keyShieldLevel))
        var loadedXP = max(0, defaults.integer(forKey: keyXP))

        if LaunchModeArgs.isUITesting {
            loaded.displayName = "Commander"
            loaded.credits = 680
            loaded.selectedWeapon = .pulseSidearm
            loaded.upgradesByWeapon[.pulseSidearm] = UpgradeTiers(barrel: 2, core: 2, optics: 2)
            loaded.soloBestWave = 7
            loaded.matchesPlayed = 12
            weaponsSet.insert(.arcCarbine)
            finishesSet.insert("finish_helios")
            loadedFinish = "finish_arctic"
            loadedShield = 2
            loadedXP = 1480
        }

        self.profile = loaded
        self.unlockedWeapons = weaponsSet
        self.unlockedFinishes = finishesSet
        self.equippedFinishID = loadedFinish
        self.shieldLevel = loadedShield
        self.xp = loadedXP
        self.squad = MultipeerSession(profile: loaded)

        if let requested = LaunchModeArgs.initialRoute {
            self.route = requested
            if case .tabs(let t) = requested {
                self.selectedTab = t
            }
            if requested == .victory {
                self.lastSummary = MatchSummary(
                    title: "VICTORY",
                    subtitle: "CORE GUARDIAN DEFEATED • WAVE 5",
                    didWin: true,
                    waveReached: 5,
                    dronesTagged: 24,
                    crits: 9,
                    accuracyPercent: 82,
                    score: 1840,
                    creditsEarned: 240,
                    xpEarned: 320,
                    mode: .soloWaves
                )
            }
        } else {
            self.route = .tabs(.home)
        }

        self.haptics.enabled = loaded.safety.hapticsEnabled
        if !LaunchModeArgs.isUITesting {
            self.audio.playMusic(.menu)
        }
    }

    var rankNumber: Int {
        max(1, (xp / 400) + 1)
    }

    var rankProgress: Double {
        Double(xp % 400) / 400.0
    }

    var rankTitle: String {
        switch rankNumber {
        case 1: return "ROOKIE"
        case 2: return "SCOUT"
        case 3: return "RANGER"
        case 4: return "STRIKER"
        case 5: return "VANGUARD"
        default: return "APEX ACE"
        }
    }

    var equippedBlaster: BlasterMetadata {
        GameCatalog.blaster(for: profile.selectedWeapon)
    }

    var equippedFinish: WeaponFinish {
        GameCatalog.finish(for: equippedFinishID)
    }

    var maxShieldHP: Int {
        100 + (shieldLevel - 1) * 20
    }

    func persist() {
        store.save(profile)
        defaults.set(unlockedWeapons.map(\.rawValue), forKey: keyUnlockedWeapons)
        defaults.set(Array(unlockedFinishes), forKey: keyUnlockedFinishes)
        defaults.set(equippedFinishID, forKey: keyFinish)
        defaults.set(shieldLevel, forKey: keyShieldLevel)
        defaults.set(xp, forKey: keyXP)
        haptics.enabled = profile.safety.hapticsEnabled
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }

    func openTab(_ tab: MainTab) {
        selectedTab = tab
        route = .tabs(tab)
        audio.play(.uiTap)
        haptics.play(.uiTap)
        if !LaunchModeArgs.isUITesting {
            audio.playMusic(.menu)
        }
    }

    func launchCombat(_ mode: CombatLaunchMode) {
        audio.play(.uiTap)
        haptics.play(.uiTap)
        let bossStart = (mode == .bossRush)
        route = .combat(mode, initialBossWave: bossStart)
        if !LaunchModeArgs.isUITesting {
            audio.playMusic(.combat)
        }
    }

    func returnHome() {
        openTab(.home)
    }

    func selectOrUnlockWeapon(_ id: WeaponID) {
        let meta = GameCatalog.blaster(for: id)
        if unlockedWeapons.contains(id) {
            profile.selectedWeapon = id
            persist()
            audio.play(.uiTap)
            haptics.play(.uiTap)
            return
        }
        guard profile.credits >= meta.unlockCost else {
            showToast("Need \(meta.unlockCost) CR to unlock \(meta.displayName)")
            return
        }
        profile.credits -= meta.unlockCost
        unlockedWeapons.insert(id)
        profile.selectedWeapon = id
        persist()
        audio.play(.crateOpen)
        haptics.play(.crit)
        showToast("Unlocked \(meta.displayName)!")
    }

    func selectOrUnlockFinish(_ finish: WeaponFinish) {
        if unlockedFinishes.contains(finish.id) {
            equippedFinishID = finish.id
            persist()
            audio.play(.uiTap)
            haptics.play(.uiTap)
            return
        }
        guard profile.credits >= finish.unlockCost else {
            showToast("Need \(finish.unlockCost) CR for \(finish.name)")
            return
        }
        profile.credits -= finish.unlockCost
        unlockedFinishes.insert(finish.id)
        equippedFinishID = finish.id
        persist()
        audio.play(.crateOpen)
        haptics.play(.crit)
        showToast("Equipped \(finish.name)!")
    }

    func upgradeWeaponTrack(_ track: UpgradeTrack) {
        if profile.applyUpgrade(weapon: profile.selectedWeapon, track: track) {
            persist()
            audio.play(.crateOpen)
            haptics.play(.crit)
        } else {
            let current = profile.upgrades(for: profile.selectedWeapon).tier(for: track)
            if current >= GameTuning.maxUpgradeTier {
                showToast("Max level reached")
            } else {
                let cost = Gunsmith.upgradeCost(currentTier: current)
                showToast("Need \(cost) CR")
            }
        }
    }

    func upgradeShield() {
        guard shieldLevel < 6 else {
            showToast("Shield at Max LV")
            return
        }
        let cost = 60 * shieldLevel
        guard profile.credits >= cost else {
            showToast("Need \(cost) CR")
            return
        }
        profile.credits -= cost
        shieldLevel += 1
        persist()
        audio.play(.crateOpen)
        haptics.play(.crit)
    }

    func openSupplyCrate() {
        let bonusCredits = Int.random(in: 75...160)
        profile.credits += bonusCredits
        xp += 60
        persist()
        audio.play(.crateOpen)
        haptics.play(.explosion)
        showToast("Supply Crate: +\(bonusCredits) CR & +60 XP!")
    }

    func finishMatch(
        mode: CombatLaunchMode,
        didWin: Bool,
        waveReached: Int,
        dronesTagged: Int,
        crits: Int,
        shotsFired: Int,
        shotsHit: Int,
        score: Int,
        subtitle: String
    ) {
        let acc = shotsFired > 0 ? Int((Double(shotsHit) / Double(shotsFired) * 100.0).rounded()) : 0
        let credits = max(40, waveReached * 35 + dronesTagged * 6 + (didWin ? 80 : 0))
        let xpGain = max(50, waveReached * 40 + crits * 12 + (didWin ? 100 : 0))

        profile.credits += credits
        xp += xpGain
        profile.matchesPlayed += 1
        profile.soloBestWave = max(profile.soloBestWave, waveReached)

        let card = TagCard(
            matchID: UUID().uuidString,
            mode: mode == .squadPractice || mode == .squadMultipeer ? .squadFFA : .soloCampaign,
            localPlayerID: "local",
            kills: dronesTagged,
            deaths: didWin ? 0 : 1,
            tags: dronesTagged,
            shotsFired: shotsFired,
            shotsHit: shotsHit,
            wavesCleared: waveReached,
            score: score,
            events: [],
            winnerIDs: didWin ? ["local"] : [],
            evenFooting: false
        )
        profile.record(card: card)
        persist()

        lastSummary = MatchSummary(
            title: didWin ? "VICTORY" : "MATCH COMPLETE",
            subtitle: subtitle,
            didWin: didWin,
            waveReached: waveReached,
            dronesTagged: dronesTagged,
            crits: crits,
            accuracyPercent: min(100, max(0, acc)),
            score: score,
            creditsEarned: credits,
            xpEarned: xpGain,
            mode: mode
        )
        audio.play(.victory)
        haptics.play(.explosion)
        if !LaunchModeArgs.isUITesting {
            audio.playMusic(.menu)
        }
        route = .victory
    }
}
