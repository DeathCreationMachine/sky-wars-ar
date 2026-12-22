import Combine
import Foundation
import MultipeerConnectivity
import SkyWarsCore

@MainActor
final class MultipeerSession: NSObject, ObservableObject {
    @Published var snapshot: MatchSnapshot
    @Published var nearbyCodes: [String] = []
    @Published var status = "Ready to Host or Join"
    @Published var isHost = false
    @Published var localPlayerID: String

    var onHitReceived: ((HitPayload) -> Void)?

    private let serviceType = "skywarsar"
    private let peerID: MCPeerID
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var sequence = 0
    private var matchID = UUID().uuidString
    private var displayName: String
    private var weaponID: WeaponID

    init(profile: PlayerProfile) {
        self.displayName = profile.displayName
        self.weaponID = profile.selectedWeapon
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
        status = "Hosting Squad \(config.squadCode)"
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
        status = "Searching for Squad \(normalized)..."
    }

    func browseNearby() {
        if session == nil { startSession() }
        browser?.stopBrowsingForPeers()
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()
        status = "Scanning nearby squads..."
    }

    func stop() {
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        session?.disconnect()
        advertiser = nil
        browser = nil
        session = nil
        isHost = false
        status = "Ready to Host or Join"
    }

    private func startSession() {
        let newSession = MCSession(peer: peerID, securityIdentity: nil, encryptionPreference: .required)
        newSession.delegate = self
        session = newSession
    }

    private func upsertLocalPlayer(isHost: Bool) {
        let player = SquadPlayer(
            id: localPlayerID,
            displayName: displayName,
            hp: GameTuning.squadMaxHP,
            isHost: isHost
        )
        snapshot = MatchStateMachine.reduce(snapshot, event: .upsertPlayer(player))
    }

    private func send<T: Encodable>(kind: PacketKind, payload: T) {
        guard let session, !session.connectedPeers.isEmpty else { return }
        sequence += 1
        guard let payloadData = try? JSONEncoder().encode(payload) else { return }
        let packet = NetPacket(
            kind: kind,
            matchID: matchID,
            senderID: localPlayerID,
            sequence: sequence,
            payload: payloadData
        )
        guard let data = try? JSONEncoder().encode(packet) else { return }
        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }
}

extension MultipeerSession: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.status = "Connected (\(session.connectedPeers.count + 1) players)"
                let player = SquadPlayer(id: peerID.displayName, displayName: peerID.displayName, hp: GameTuning.squadMaxHP)
                self.snapshot = MatchStateMachine.reduce(self.snapshot, event: .upsertPlayer(player))
            case .connecting:
                self.status = "Connecting to \(peerID.displayName)..."
            case .notConnected:
                self.status = "Peer disconnected"
            @unknown default:
                break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let packet = try? JSONDecoder().decode(NetPacket.self, from: data) else { return }
        Task { @MainActor in
            if packet.kind == .hit, let hit = try? JSONDecoder().decode(HitPayload.self, from: packet.payload) {
                self.onHitReceived?(hit)
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

extension MultipeerSession: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        Task { @MainActor in
            invitationHandler(true, self.session)
        }
    }
}

extension MultipeerSession: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        let code = info?["code"] ?? ""
        Task { @MainActor in
            if !code.isEmpty, !self.nearbyCodes.contains(code) {
                self.nearbyCodes.append(code)
            }
            if !self.snapshot.config.squadCode.isEmpty,
               code == self.snapshot.config.squadCode,
               let session = self.session {
                browser.invitePeer(peerID, to: session, withContext: nil, timeout: 10)
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}
}
