// FeatureChat/Data/DTOs/Realtime/MessageFlagDTO.swift
//
// Payloads Core reads on `pin-message`, `unpin-message`, `star-message`,
// `unstar-message` and `report-message` (backend, 23 Nov 2026): flat, the same
// fields as the REST routes. Identity comes from the session; a refusal goes
// back to the sender on the MQTT error topic.

import Foundation
import WaanguCoreKit

/// `pin-message`, `unpin-message`, `star-message`, `unstar-message`:
/// `codeMessage` and `userId` required, `conversationId`.
public struct OutboundMessageFlagDTO: Codable, Sendable, Equatable {
    public let sessionId: String
    public let codeMessage: String
    public let conversationId: String
    public let userId: String

    public init(
        codeMessage: String,
        conversationId: String,
        userId: String,
        sessionId: String = CurrentSessionInfo.shared.sessionId
    ) {
        self.sessionId = sessionId
        self.codeMessage = codeMessage
        self.conversationId = conversationId
        self.userId = userId
    }
}

/// `report-message`: `codeMessage`, `conversationId`, `userId`, `reason`
/// (required, one of `MessageReportReason`), `comment`.
public struct OutboundReportMessageDTO: Codable, Sendable, Equatable {
    public let sessionId: String
    public let codeMessage: String
    public let conversationId: String
    public let userId: String
    public let reason: String
    public let comment: String?

    public init(
        codeMessage: String,
        conversationId: String,
        userId: String,
        reason: String,
        comment: String?,
        sessionId: String = CurrentSessionInfo.shared.sessionId
    ) {
        self.sessionId = sessionId
        self.codeMessage = codeMessage
        self.conversationId = conversationId
        self.userId = userId
        self.reason = reason
        self.comment = comment
    }
}

/// `forward-message` (MESSENGER-05.4): `originalCodeMessage`, `conversationId`
/// (where it was read), `targetConversationIds` (not empty), `senderId`,
/// `senderName`. Core checks the sender can read the original, creates the
/// copies, and records its file in each target conversation.
public struct OutboundForwardMessageDTO: Codable, Sendable, Equatable {
    public let sessionId: String
    /// The copy's id for a single target; with several, Core derives one per
    /// target from it. Echoed in the ACK, so a refusal can be matched.
    public let codeMessage: String
    public let originalCodeMessage: String
    public let conversationId: String
    public let targetConversationIds: [String]
    public let senderId: String
    public let senderName: String

    public init(
        originalCodeMessage: String,
        conversationId: String,
        targetConversationIds: [String],
        senderId: String,
        senderName: String,
        codeMessage: String,
        sessionId: String = CurrentSessionInfo.shared.sessionId
    ) {
        self.sessionId = sessionId
        self.codeMessage = codeMessage
        self.originalCodeMessage = originalCodeMessage
        self.conversationId = conversationId
        self.targetConversationIds = targetConversationIds
        self.senderId = senderId
        self.senderName = senderName
    }
}
