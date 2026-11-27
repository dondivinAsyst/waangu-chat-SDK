// FeatureChat/Data/DTOs/MessageDeleteDTO.swift
import Foundation

// Topic IN: waangu-chat/delete-message
// {
//   "senderId": "...",
//   "conversationId": "...",
//   "codeMessage": "...",
//   "forEveryone": true
// }

public struct OutboundMessageDeleteDTO: Codable, Sendable {
    public let sessionId: String
    public let senderId: String
    public let conversationId: String
    public let codeMessage: String
    public let forEveryone: Bool

    public init(
        senderId: String,
        conversationId: String,
        codeMessage: String,
        forEveryone: Bool,
        sessionId: String = CurrentSessionInfo.shared.sessionId
    ) {
        self.sessionId = sessionId
        self.senderId = senderId
        self.conversationId = conversationId
        self.codeMessage = codeMessage
        self.forEveryone = forEveryone
    }
}

public struct InboundMessageDeleteDTO: Codable, Sendable {
    public let senderId: String?
    public let conversationId: String?
    public let codeMessage: String?
    public let messageId: String?
    public let forEveryone: Bool?
    public let deletedBy: String?
    public let userId: String?
    public let scope: String?
    public let timestamp: Double?
    public let deletedAt: String?

    public var resolvedMessageId: String? {
        let code = codeMessage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !code.isEmpty { return code }
        let legacy = messageId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return legacy.isEmpty ? nil : legacy
    }

    public var resolvedForEveryone: Bool {
        if let forEveryone { return forEveryone }
        let normalized = scope?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return normalized == "everyone"
    }

    public var resolvedDeleterId: String? {
        let by = deletedBy?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !by.isEmpty { return by }
        let sender = senderId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return sender.isEmpty ? nil : sender
    }
}

// MARK: - Outbox decoding
//
// The outbox stores this payload and decodes it again to resend it. Items saved before
// `sessionId` existed have no such key: they take the current session instead of failing
// to decode and never being sent.

extension OutboundMessageDeleteDTO {
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            senderId: try c.decode(String.self, forKey: .senderId),
            conversationId: try c.decode(String.self, forKey: .conversationId),
            codeMessage: try c.decode(String.self, forKey: .codeMessage),
            forEveryone: try c.decode(Bool.self, forKey: .forEveryone),
            sessionId: try c.decodeIfPresent(String.self, forKey: .sessionId) ?? CurrentSessionInfo.shared.sessionId
        )
    }
}
