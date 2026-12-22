import AVFoundation
import Foundation

enum SoundCue: String, CaseIterable {
    case firePulse = "sfx_fire_pulse"
    case fireHeavy = "sfx_fire_heavy"
    case fireRail = "sfx_fire_rail"
    case hitConfirm = "sfx_hit_confirm"
    case critHit = "sfx_crit_hit"
    case shieldHit = "sfx_shield_hit"
    case explosion = "sfx_explosion"
    case reload = "sfx_reload"
    case playerHit = "sfx_player_hit"
    case bossWarning = "sfx_boss_warning"
    case uiTap = "sfx_ui_tap"
    case victory = "sfx_victory"
    case crateOpen = "sfx_crate_open"
}

enum MusicTrack: String {
    case menu = "music_menu"
    case combat = "music_combat"
}

@MainActor
final class AudioManager: ObservableObject {
    @Published var sfxEnabled: Bool {
        didSet { UserDefaults.standard.set(sfxEnabled, forKey: "skywars.sfxEnabled") }
    }
    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: "skywars.musicEnabled")
            if musicEnabled {
                if let currentTrack { playMusic(currentTrack) }
            } else {
                musicPlayer?.stop()
            }
        }
    }

    private var sfxPools: [SoundCue: [AVAudioPlayer]] = [:]
    private var poolIndices: [SoundCue: Int] = [:]
    private var musicPlayer: AVAudioPlayer?
    private var currentTrack: MusicTrack?
    private var sessionConfigured = false

    init() {
        let defaults = UserDefaults.standard
        self.sfxEnabled = defaults.object(forKey: "skywars.sfxEnabled") as? Bool ?? true
        self.musicEnabled = defaults.object(forKey: "skywars.musicEnabled") as? Bool ?? true
        configureSession()
        preloadSFX()
    }

    private func configureSession() {
        guard !sessionConfigured else { return }
        sessionConfigured = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func preloadSFX() {
        for cue in SoundCue.allCases {
            guard let url = AssetLocator.url(forResource: cue.rawValue, withExtension: "wav") else { continue }
            var pool: [AVAudioPlayer] = []
            let copies = (cue == .firePulse || cue == .hitConfirm || cue == .critHit) ? 3 : 2
            for _ in 0..<copies {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.prepareToPlay()
                    pool.append(player)
                }
            }
            if !pool.isEmpty {
                sfxPools[cue] = pool
                poolIndices[cue] = 0
            }
        }
    }

    func play(_ cue: SoundCue, volume: Float = 0.85) {
        guard sfxEnabled else { return }
        guard let pool = sfxPools[cue], !pool.isEmpty else { return }
        let idx = (poolIndices[cue] ?? 0) % pool.count
        poolIndices[cue] = (idx + 1) % pool.count
        let player = pool[idx]
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    func playMusic(_ track: MusicTrack) {
        currentTrack = track
        guard musicEnabled else {
            musicPlayer?.stop()
            return
        }
        if let existing = musicPlayer, existing.isPlaying,
           existing.url?.deletingPathExtension().lastPathComponent == track.rawValue {
            return
        }
        guard let url = AssetLocator.url(forResource: track.rawValue, withExtension: "m4a") else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = track == .menu ? 0.34 : 0.42
            player.prepareToPlay()
            player.play()
            musicPlayer = player
        } catch {
            musicPlayer = nil
        }
    }

    func stopMusic() {
        musicPlayer?.stop()
    }
}
