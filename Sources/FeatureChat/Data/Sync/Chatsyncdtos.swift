// MARK: - FeatureChat/Data/DTOs/ChatSyncDTOs.swift


import Foundation
import WaanguCoreKit

// ═════════════════════════════════════════════════════════════════
// MARK: - Sync Event Envelope (descendant : serveur → client)
// ═════════════════════════════════════════════════════════════════

/// Enveloppe d'événement de synchro — reçue via pull HTTP et MQTT live.
///
/// Le `type` détermine quel Inbound*DTO existant se trouve dans `payload` :
///
///   type                      → decodePayload(as:)
///   ─────────────────────────────────────────────────────
///   "message"                 → InboundMessageDTO
///   "reaction"                → BackendMessageReactionEventDTO / InboundReactMessageDTO
///   "reaction_removed"        → BackendMessageReactionEventDTO
///   "pin"                     → InboundPinEventDTO
///   "delivery_receipt"        → InboundDeliveryReceiptDTO
///   "message_edited"          → InboundMessageEditDTO
///   "message_deleted"         → InboundMessageDeleteDTO
///   "delete_ack" / "delete_failed" → delete-for-everyone ACK
///   "participant_event"       → InboundParticipantEventDTO
///   "conversation_event"      → InboundConversationEventDTO
///   "status_event"            → InboundStatusEventDTO (legacy)
///   "story_created"           → InboundStoryCreatedDTO
///   "story_viewed"            → InboundStoryViewedDTO
///   "story_deleted"           → InboundStoryDeletedDTO
///   "story_reacted"           → InboundStoryReactedDTO
///   "story_expired"           → InboundStoryExpiredDTO
///   "user_presence"           → PresencePayloadDTO
///   "presence"                → InboundPresenceDTO (MQTT typing uniquement)
///   "call_event"              → InboundCallEventDTO (MQTT uniquement)
public struct ChatSyncEventDTO: Codable, Sendable {
    public let type: String
    public let referenceId: String?
    public let conversationId: String?
    public let payload: AnyCodablePayload?
    public let at: Double

    public var date: Date { Date(timeIntervalSince1970: at) }

    /// The type given to a `SESSION_REVOKED` event once parsed.
    static let sessionRevokedType = "session_revoked"
    /// `MESSAGE_READ` with `fromSelf`: this account read the message on another device.
    static let readElsewhereType = "read_elsewhere"
    /// Core's answer to a message command (pin, star, report, forward, vote…):
    /// `ACK` with `status: SUCCESS`, or a refusal with `ERROR`. Payload: the
    /// normalised `operation`, `status`, `error` (reason, English text),
    /// `codeMessage` and `conversationId` echoed from the request.
    static let commandSettledType = "command_settled"
    var isSessionRevocation: Bool { type == Self.sessionRevokedType }

    /// Décode le payload vers un Inbound*DTO existant.
    public func decodePayload<T: Decodable>(as type: T.Type) -> T? {
        guard let data = payload?.rawData else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// Capture le JSON brut du payload sans le décoder immédiatement.
public struct AnyCodablePayload: Codable, Sendable {
    public let rawData: Data

    public init(rawData: Data) { self.rawData = rawData }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let dict = try? container.decode([String: CodableValue].self) {
            rawData = try JSONEncoder().encode(dict)
        } else if let array = try? container.decode([CodableValue].self) {
            rawData = try JSONEncoder().encode(array)
        } else if let str = try? container.decode(String.self),
                  let data = str.data(using: .utf8) {
            rawData = data
        } else {
            rawData = Data()
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let obj = try? JSONSerialization.jsonObject(with: rawData) {
            try container.encode(CodableValue(obj))
        }
    }
}

// ═════════════════════════════════════════════════════════════════
// MARK: - CodableValue helper
// ═════════════════════════════════════════════════════════════════

enum CodableValue: Codable, Sendable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([CodableValue])
    case dict([String: CodableValue])
    case null

    init(_ value: Any) {
        switch value {
        case let b as Bool:          self = .bool(b)
        case let i as Int:           self = .int(i)
        case let d as Double:        self = .double(d)
        case let s as String:        self = .string(s)
        case let a as [Any]:         self = .array(a.map { CodableValue($0) })
        case let d as [String: Any]: self = .dict(d.mapValues { CodableValue($0) })
        default:                     self = .null
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let b = try? container.decode(Bool.self)                        { self = .bool(b) }
        else if let i = try? container.decode(Int.self)                    { self = .int(i) }
        else if let d = try? container.decode(Double.self)                 { self = .double(d) }
        else if let s = try? container.decode(String.self)                 { self = .string(s) }
        else if let a = try? container.decode([CodableValue].self)         { self = .array(a) }
        else if let d = try? container.decode([String: CodableValue].self) { self = .dict(d) }
        else { self = .null }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v):    try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v):   try container.encode(v)
        case .array(let v):  try container.encode(v)
        case .dict(let v):   try container.encode(v)
        case .null:          try container.encodeNil()
        }
    }
}
