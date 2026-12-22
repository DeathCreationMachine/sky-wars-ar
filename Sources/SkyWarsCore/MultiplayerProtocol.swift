import Foundation

public enum PacketKind: String, Codable, Sendable {
    case hello
    case lobby
    case start
    case countdown
    case hit
    case vitals
    case result
    case abort
}

public struct NetPacket: Codable, Equatable, Sendable {
    public var kind: PacketKind
    public var matchID: String
    public var senderID: String
    public var sequence: Int
    public var payload: Data

    public init(kind: PacketKind, matchID: String, senderID: String, sequence: Int, payload: Data) {
        self.kind = kind
        self.matchID = matchID
        self.senderID = senderID
        self.sequence = sequence
        self.payload = payload
    }
}

public struct HelloPayload: Codable, Equatable, Sendable {
    public var displayName: String
    public var squadCode: String
    public var weaponID: WeaponID
    public var upgrades: UpgradeTiers
}

public struct LobbyPayload: Codable, Equatable, Sendable {
    public var config: MatchConfig
    public var players: [SquadPlayer]
    public var phase: MatchPhase
}

public struct HitPayload: Codable, Equatable, Sendable {
    public var shooterID: String
    public var targetID: String
    public var damage: Int
    public var weaponID: WeaponID
    public var clientTime: TimeInterval
    public var lockConfidence: Double
}

public struct VitalsPayload: Codable, Equatable, Sendable {
    public var players: [SquadPlayer]
    public var timeRemaining: TimeInterval
    public var phase: MatchPhase
}

public struct ResultPayload: Codable, Equatable, Sendable {
    public var winnerIDs: [String]
    public var reason: String
    public var players: [SquadPlayer]
}

public enum PacketCodec {
    public static func encode<T: Encodable>(_ value: T) throws -> Data {
        try ProfileCoding.encoder.encode(value)
    }

    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try ProfileCoding.decoder.decode(type, from: data)
    }

    public static func wrap<T: Encodable>(
        kind: PacketKind,
        matchID: String,
        senderID: String,
        sequence: Int,
        payload: T
    ) throws -> Data {
        let inner = try encode(payload)
        let packet = NetPacket(
            kind: kind,
            matchID: matchID,
            senderID: senderID,
            sequence: sequence,
            payload: inner
        )
        return try encode(packet)
    }

    public static func unwrap(_ data: Data) throws -> NetPacket {
        try decode(NetPacket.self, from: data)
    }
}

public enum HitAuthority {
    /// Host accepts a hit only when the shooter reported a confident on-device lock.
    public static func accepts(_ hit: HitPayload, minimumConfidence: Double = 0.55) -> Bool {
        hit.damage > 0 && hit.lockConfidence >= minimumConfidence && hit.shooterID != hit.targetID
    }
}
