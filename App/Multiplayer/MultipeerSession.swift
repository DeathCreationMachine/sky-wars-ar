import Combine
import Foundation
import MultipeerConnectivity
import SkyWarsCore
import UIKit

@MainActor
final class MultipeerSession: NSObject, ObservableObject {
    @Published var snapshot: MatchSnapshot
    @Published var nearbyCodes: [String] = []
    @Published var status = "Idle"
    @Published var isHost = false
    @Published var localPlayerID: String

    var onHitReceived: ((HitPayload) -> Void)?
    var onTagged: ((Int) -> Void)?

    private let serviceType = "skywarsar"
    private let peerID: MCPeerID
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var sequence = 0
    private var matchID = UUID().uuidString
    private var countdownTimer: Timer?
    private var matchTimer: Timer?
    private var displayName: String
    private var weaponID: WeaponID
    private var upgrades: UpgradeTiers

    init(profile: PlayerProfile) {
        self.displayName = profile.displayName
        self.weaponID = profile.selectedWeapon
        self.upgrades = profile.upgrades(for: profile.selectedWeapon)
        let suffix = String(UUID().uuidString.prefix(4))
        let shortName = String(profile.displayName.prefix(8))
        self.peerID = MCPeerID(displayName: "\(shortName)-\(suffix)")
        self.localPlayerID = peerID.displayName
        self.snapshot = MatchSnapshot(config: MatchConfig(evenFooting: profile.evenFootingPreferred))
        super.init()
    }

    func host(format: SquadFormat, evenFooting: Bool) {
        stop()
        isHost = true
        var config = MatchConfig(format: format, evenFooting: evenFooting)
        config.squadCode = SquadCode.generate()
        snapshot = MatchSnapshot(config: config)
        matchID = UUID().uuidString
        startSession()
        advertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: ["code": config.squadCode],
            serviceType: serviceType
        )
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()
        upsertLocalPlayer(isHost: true)
        status = "Hosting \(config.squadCode)"
    }

    func join(code: String) {
        stop()
        isHost = false
        let normalized = SquadCode.normalize(code)
        snapshot.config.squadCode = normalized
        startSession()
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
        status = "Looking for \(normalized)"
    }

    func browseNearby() {
        if session == nil { startSession() }
        browser?.stopBrowsingForPeers()
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
        status = "Scanning nearby squads"
    }

    func startMatch() {
        guard isHost else { return }
        snapshot = MatchStateMachine.reduce(snapshot, event: .hostStart)
        broadcastLobby()
        if snapshot.phase == .countdown {
            beginCountdown()
        }
    }

    func sendHit(targetID: String, damage: Int, locked: Bool, confidence: Double) {
        let payload = HitPayload(
            shooterID: localPlayerID,
            targetID: targetID,
            damage: damage,
            weaponID: weaponID,
            clientTime: Date().timeIntervalSince1970,
            lockConfidence: locked ? confidence : 0.1
        )
        if isHost {
            applyHit(payload)
        } else {
            send(kind: .hit, payload: payload)
        }
    }

    func debugFillOpponent() {
        if snapshot.players.isEmpty {
            host(format: snapshot.config.format, evenFooting: snapshot.config.evenFooting)
        }
        let foe = SquadPlayer(id: "debug-foe", displayName: "DEBUG FOE", hp: GameTuning.squadMaxHP)
        snapshot = MatchStateMachine.reduce(snapshot, event: .upsertPlayer(foe))
        status = "Single-phone debug opponent added"
    }

    func debugBeginActive() {
        debugFillOpponent()
        snapshot = MatchStateMachine.reduce(snapshot, event: .hostStart)
        snapshot.phase = .active
        snapshot.timeRemaining = snapshot.config.durationSeconds
        status = "Debug match active"
        beginMatchClock()
    }

    func stop() {
        countdownTimer?.invalidate()
        matchTimer?.invalidate()
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        session?.disconnect()
        advertiser = nil
        browser = nil
        session = nil
    }

    private func startSession() {
        let session = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        self.session = session
    }

    private func upsertLocalPlayer(isHost: Bool) {
        let player = SquadPlayer(
            id: localPlayerID,
            displayName: displayName,
            isHost: isHost,
            weaponID: weaponID,
            upgrades: upgrades
        )
        snapshot = MatchStateMachine.reduce(snapshot, event: .upsertPlayer(player))
    }

    private func beginCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            // Timers scheduled from the main actor fire on the main run loop.
            MainActor.assumeIsolated {
                self?.countdownTick()
            }
        }
    }

    private func countdownTick() {
        snapshot = MatchStateMachine.countdownPulse(snapshot)
        broadcastLobby()
        if snapshot.phase == .active {
            countdownTimer?.invalidate()
            beginMatchClock()
        }
    }

    private func beginMatchClock() {
        matchTimer?.invalidate()
        matchTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            // Timers scheduled from the main actor fire on the main run loop.
            MainActor.assumeIsolated {
                self?.matchTick()
            }
        }
    }

    private func matchTick() {
        guard isHost else { return }
        snapshot = MatchStateMachine.reduce(snapshot, event: .tick(0.25))
        broadcastVitals()
        if snapshot.phase == .result {
            matchTimer?.invalidate()
            send(kind: .result, payload: ResultPayload(
                winnerIDs: snapshot.winnerIDs,
                reason: snapshot.resultReason,
                players: snapshot.players
            ))
        }
    }

    private func applyHit(_ hit: HitPayload) {
        guard HitAuthority.accepts(hit) else { return }
        let before = snapshot.players.first { $0.id == hit.targetID }?.hp ?? 0
        snapshot = MatchStateMachine.reduce(
            snapshot,
            event: .applyHit(shooterID: hit.shooterID, targetID: hit.targetID, damage: hit.damage)
        )
        let after = snapshot.players.first { $0.id == hit.targetID }?.hp ?? 0
        if hit.targetID == localPlayerID, after < before {
            onTagged?(before - after)
        }
        onHitReceived?(hit)
        broadcastVitals()
        if snapshot.phase == .result {
            send(kind: .result, payload: ResultPayload(
                winnerIDs: snapshot.winnerIDs,
                reason: snapshot.resultReason,
                players: snapshot.players
            ))
        }
    }

    private func broadcastLobby() {
        send(kind: .lobby, payload: LobbyPayload(config: snapshot.config, players: snapshot.players, phase: snapshot.phase))
    }

    private func broadcastVitals() {
        send(kind: .vitals, payload: VitalsPayload(
            players: snapshot.players,
            timeRemaining: snapshot.timeRemaining,
            phase: snapshot.phase
        ))
    }

    private func send<T: Encodable>(kind: PacketKind, payload: T) {
        sequence += 1
        guard let session, !session.connectedPeers.isEmpty else { return }
        guard let data = try? PacketCodec.wrap(
            kind: kind,
            matchID: matchID,
            senderID: localPlayerID,
            sequence: sequence,
            payload: payload
        ) else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }

    private func handle(_ data: Data, from peer: MCPeerID) {
        guard let packet = try? PacketCodec.unwrap(data) else { return }
        switch packet.kind {
        case .hello:
            if let hello = try? PacketCodec.decode(HelloPayload.self, from: packet.payload), isHost {
                let player = SquadPlayer(
                    id: packet.senderID,
                    displayName: hello.displayName,
                    weaponID: hello.weaponID,
                    upgrades: hello.upgrades
                )
                snapshot = MatchStateMachine.reduce(snapshot, event: .upsertPlayer(player))
                broadcastLobby()
            }
        case .lobby:
            if let lobby = try? PacketCodec.decode(LobbyPayload.self, from: packet.payload), !isHost {
                snapshot.config = lobby.config
                snapshot.players = lobby.players
                snapshot.phase = lobby.phase
            }
        case .hit:
            if let hit = try? PacketCodec.decode(HitPayload.self, from: packet.payload), isHost {
                applyHit(hit)
            }
        case .vitals:
            if let vitals = try? PacketCodec.decode(VitalsPayload.self, from: packet.payload), !isHost {
                snapshot.players = vitals.players
                snapshot.timeRemaining = vitals.timeRemaining
                snapshot.phase = vitals.phase
                if let me = vitals.players.first(where: { $0.id == localPlayerID }), me.hp < GameTuning.squadMaxHP {
                    onTagged?(0)
                }
            }
        case .result:
            if let result = try? PacketCodec.decode(ResultPayload.self, from: packet.payload) {
                snapshot.phase = .result
                snapshot.winnerIDs = result.winnerIDs
                snapshot.resultReason = result.reason
                snapshot.players = result.players
            }
        case .start, .countdown, .abort:
            break
        }
        _ = peer
    }
}

extension MultipeerSession: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.status = "Connected to \(peerID.displayName)"
                if !self.isHost {
                    self.send(kind: .hello, payload: HelloPayload(
                        displayName: self.displayName,
                        squadCode: self.snapshot.config.squadCode,
                        weaponID: self.weaponID,
                        upgrades: self.upgrades
                    ))
                }
            case .connecting:
                self.status = "Connecting"
            case .notConnected:
                self.status = "Disconnected"
                if self.isHost {
                    self.snapshot = MatchStateMachine.reduce(self.snapshot, event: .removePlayer(peerID.displayName))
                    self.broadcastLobby()
                }
            @unknown default:
                break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.handle(data, from: peerID)
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

extension MultipeerSession: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        Task { @MainActor in
            invitationHandler(true, self.session)
        }
    }
}

extension MultipeerSession: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        Task { @MainActor in
            let code = info?["code"] ?? ""
            if !code.isEmpty && !self.nearbyCodes.contains(code) {
                self.nearbyCodes.append(code)
            }
            let wanted = self.snapshot.config.squadCode
            if wanted.isEmpty || code == wanted || self.status.hasPrefix("Scanning") {
                if let session = self.session {
                    browser.invitePeer(peerID, to: session, withContext: nil, timeout: 12)
                    self.status = "Inviting \(peerID.displayName)"
                }
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}
}
