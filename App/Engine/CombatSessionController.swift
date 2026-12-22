import Combine
import Foundation
import SkyWarsCore
import SwiftUI

struct DamagePopup: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isCrit: Bool
    let xFraction: CGFloat
    let yFraction: CGFloat
}

enum HitMarkerKind: Equatable {
    case none
    case normal
    case crit
    case shield
}

struct ActiveEnemy: Identifiable {
    let id: UUID
    let archetype: DroneArchetype?
    let bossKind: BossKind?
    let modelName: String
    let displayName: String
    var hp: Int
    let maxHP: Int
    var shieldHP: Int
    let maxShieldHP: Int
    var position: SIMD3<Float>
    var baseOrbitAngle: Float
    var orbitRadius: Float
    var orbitSpeed: Float
    var baseHeight: Float
    var fireCooldown: Float
}

@MainActor
final class CombatSessionController: ObservableObject {
    @Published var wave: Int
    @Published var score: Int = 0
    @Published var playerShield: Int
    @Published var maxShield: Int
    @Published var ammo: Int
    @Published var maxAmmo: Int
    @Published var isReloading: Bool = false
    @Published var isZoomed: Bool = false
    @Published var isPaused: Bool = false
    @Published var empCharge: Double = 1.0

    @Published var bossActive: Bool = false
    @Published var bossName: String = ""
    @Published var bossHP: Int = 0
    @Published var bossMaxHP: Int = 1
    @Published var bossPhase: Int = 1

    @Published var hitMarker: HitMarkerKind = .none
    @Published var damageFlashOpacity: Double = 0
    @Published var empFlashOpacity: Double = 0
    @Published var damagePopups: [DamagePopup] = []
    @Published var offScreenLeftThreat: Bool = false
    @Published var offScreenRightThreat: Bool = false
    @Published var waveBannerText: String? = nil

    @Published var kills: Int = 0
    @Published var crits: Int = 0
    @Published var shotsFired: Int = 0
    @Published var shotsHit: Int = 0
    @Published var squadTimeRemaining: Int = 90
    @Published var squadLeaderLine: String = ""

    let mode: CombatLaunchMode
    let weaponMeta: BlasterMetadata
    let finish: WeaponFinish
    let weaponStats: ResolvedWeaponStats

    var onFireCommand: (() -> Void)?
    var onReloadCommand: (() -> Void)?
    var onEMPCommand: (() -> Void)?
    var onMatchFinished: ((Bool, String) -> Void)?

    private let audio: AudioManager
    private let haptics: HapticsService
    private let reducedFlashes: Bool
    private var lastFireTime: TimeInterval = 0
    private var squadTimer: Timer?

    init(model: AppModel, mode: CombatLaunchMode, initialBossWave: Bool) {
        self.mode = mode
        self.audio = model.audio
        self.haptics = model.haptics
        self.reducedFlashes = model.profile.safety.reducedFlashes
        self.weaponMeta = model.equippedBlaster
        self.finish = model.equippedFinish

        let upgrades = model.profile.upgrades(for: model.profile.selectedWeapon)
        let stats = Gunsmith.resolve(weaponID: model.profile.selectedWeapon, upgrades: upgrades, evenFooting: false)
        self.weaponStats = stats

        self.maxShield = model.maxShieldHP
        self.playerShield = initialBossWave ? Int(Double(model.maxShieldHP) * 0.84) : Int(Double(model.maxShieldHP) * 0.78)
        let magazineCapacity = max(12, stats.magazineSize)
        self.maxAmmo = magazineCapacity
        self.ammo = initialBossWave ? max(1, magazineCapacity / 2) : max(1, Int(Double(magazineCapacity) * 0.68))
        self.wave = initialBossWave ? 5 : 2
        self.bossActive = initialBossWave

        if initialBossWave {
            self.bossName = "CORE GUARDIAN"
            self.bossMaxHP = 600
            self.bossHP = 320
            self.bossPhase = 2
            self.score = 1240
        } else {
            self.score = 420
            self.offScreenLeftThreat = LaunchModeArgs.isUITesting
            self.offScreenRightThreat = LaunchModeArgs.isUITesting
        }

        if LaunchModeArgs.isUITesting {
            self.damagePopups = initialBossWave
                ? [DamagePopup(text: "CRIT 110!", isCrit: true, xFraction: 0.54, yFraction: 0.36)]
                : [DamagePopup(text: "+45", isCrit: false, xFraction: 0.63, yFraction: 0.32)]
        }

        if mode == .squadPractice || mode == .squadMultipeer {
            self.squadLeaderLine = "YOU 4 • NOVA-BOT 3 • VEGA-BOT 2"
            startSquadClock()
        }
    }

    func cleanup() {
        squadTimer?.invalidate()
        squadTimer = nil
    }

    private func startSquadClock() {
        guard !LaunchModeArgs.isUITesting else { return }
        squadTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isPaused else { return }
                self.squadTimeRemaining = max(0, self.squadTimeRemaining - 1)
                if self.squadTimeRemaining == 0 {
                    self.cleanup()
                    self.onMatchFinished?(true, "SQUAD PRACTICE COMPLETE")
                }
            }
        }
    }

    func toggleZoom() {
        isZoomed.toggle()
        audio.play(.uiTap, volume: 0.6)
        haptics.play(.uiTap)
    }

    func triggerFire() {
        guard !isPaused, !isReloading else { return }
        let now = Date().timeIntervalSince1970
        guard now - lastFireTime >= weaponStats.fireInterval else { return }
        if ammo <= 0 {
            triggerReload()
            return
        }
        lastFireTime = now
        ammo -= 1
        shotsFired += 1
        audio.play(weaponMeta.fireSound, volume: 0.85)
        haptics.play(.fire)
        onFireCommand?()

        if ammo == 0 {
            triggerReload()
        }
    }

    func triggerReload() {
        guard !isReloading, ammo < maxAmmo else { return }
        isReloading = true
        audio.play(.reload, volume: 0.8)
        haptics.play(.reload)
        onReloadCommand?()
        let delay = UInt64(max(0.85, weaponStats.reloadSeconds) * 1_000_000_000)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: delay)
            self.ammo = self.maxAmmo
            self.isReloading = false
        }
    }

    func triggerEMP() {
        guard !isPaused, empCharge >= 1.0 else { return }
        empCharge = 0
        audio.play(.explosion, volume: 0.9)
        haptics.play(.explosion)
        if !reducedFlashes {
            empFlashOpacity = 0.42
            withAnimation(.easeOut(duration: 0.45)) {
                empFlashOpacity = 0
            }
        }
        onEMPCommand?()
    }

    func registerHit(damage: Int, isCrit: Bool, hitShield: Bool, killed: Bool, screenX: CGFloat, screenY: CGFloat) {
        shotsHit += 1
        empCharge = min(1.0, empCharge + 0.14)
        if isCrit { crits += 1 }
        if killed {
            kills += 1
            score += isCrit ? 140 : 100
            audio.play(.explosion, volume: 0.88)
            haptics.play(.explosion)
        } else if hitShield {
            audio.play(.shieldHit, volume: 0.82)
            haptics.play(.shieldHit)
        } else if isCrit {
            audio.play(.critHit, volume: 0.9)
            haptics.play(.crit)
        } else {
            audio.play(.hitConfirm, volume: 0.78)
            haptics.play(.fire)
        }

        if mode == .squadPractice {
            let botA = max(1, kills - 1)
            let botB = max(0, kills / 2)
            squadLeaderLine = "YOU \(kills) • NOVA-BOT \(botA) • VEGA-BOT \(botB)"
        }

        hitMarker = hitShield ? .shield : (isCrit ? .crit : .normal)
        let popup = DamagePopup(
            text: isCrit ? "CRIT \(damage)!" : "+\(damage)",
            isCrit: isCrit,
            xFraction: min(0.84, max(0.16, screenX)),
            yFraction: min(0.72, max(0.22, screenY))
        )
        damagePopups.append(popup)
        if damagePopups.count > 5 { damagePopups.removeFirst() }

        let popupID = popup.id
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 160_000_000)
            if self.hitMarker != .none { self.hitMarker = .none }
            try? await Task.sleep(nanoseconds: 580_000_000)
            self.damagePopups.removeAll { $0.id == popupID }
        }
    }

    func registerPlayerHit(damage: Int) {
        guard !isPaused else { return }
        playerShield = max(0, playerShield - damage)
        audio.play(.playerHit, volume: 0.85)
        haptics.play(.playerHit)
        if !reducedFlashes {
            damageFlashOpacity = 0.55
            withAnimation(.easeOut(duration: 0.35)) {
                damageFlashOpacity = 0
            }
        }
        if playerShield == 0 {
            cleanup()
            onMatchFinished?(false, "SHIELDS DEPLETED • WAVE \(wave)")
        }
    }

    func updateBossState(active: Bool, name: String, hp: Int, maxHP: Int) {
        bossActive = active
        bossName = name
        bossHP = max(0, hp)
        bossMaxHP = max(1, maxHP)
        let ratio = Double(bossHP) / Double(bossMaxHP)
        bossPhase = ratio > 0.66 ? 3 : (ratio > 0.33 ? 2 : 1)
    }

    func announceWave(_ text: String, isBoss: Bool) {
        waveBannerText = text
        if isBoss {
            audio.play(.bossWarning, volume: 0.9)
            haptics.play(.bossWarning)
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if self.waveBannerText == text {
                self.waveBannerText = nil
            }
        }
    }

    func completeWave(nextWave: Int, bossCleared: Bool) {
        if bossCleared && mode == .bossRush {
            cleanup()
            onMatchFinished?(true, "\(bossName) DEFEATED • BOSS RUSH")
            return
        }
        wave = nextWave
        playerShield = min(maxShield, playerShield + 24)
    }
}
