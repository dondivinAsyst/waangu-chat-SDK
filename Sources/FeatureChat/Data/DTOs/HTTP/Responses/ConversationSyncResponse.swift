//
//  ConversationSyncResponse.swift
//  FeatureChat
//
//  Conversation synchronization response DTOs
//  Endpoint: GET /api/v1/me/conversations/sync
//

import Foundation
import WaanguCoreKit

// MARK: - Main Response

public struct ConversationSyncResponseDTO: Codable {
    let success: Bool
    let data: ConversationSyncDataDTO?
    let nextCursor: String?
    let prevCursor: String?
    let hasMore: Bool?  // Made optional - may not be present in all responses
    let count: Int?
    let message: String?
    let timestamp: String?
}

// MARK: - Data Container

public struct ConversationSyncDataDTO: Codable {
    let serverTime: String
    let nextSinceCursor: String?
    let changedConversations: [ChangedConversationDTO]
    /// Paging (contract V4 §4): the server sends these inside `data`. While
    /// `hasMore`, ask again with the same `since` and `cursor = nextCursor`.
    let hasMore: Bool?
    let nextCursor: String?
    /// Where the next sync starts, in server time (a few seconds before
    /// `serverTime`, so changes written at the edge are not skipped).
    let nextSince: String?
    /// Conversations this account no longer sees (sync contract): left or
    /// removed from the group (`NO_LONGER_MEMBER`) or `DELETED`. Sent on the
    /// first page of a round; the client deletes them locally.
    let removedConversations: [RemovedConversationDTO]?
}

// MARK: - Removed Conversation

public struct RemovedConversationDTO: Codable {
    let conversationId: String
    /// `NO_LONGER_MEMBER` or `DELETED`. Both mean the same thing here: the
    /// conversation leaves this device.
    let reason: String?
}

// MARK: - Changed Conversation

public struct ChangedConversationDTO: Codable {
    let conversationId: String  // For GROUP: this IS the groupId
    /// "DIRECT", "GROUP", or "BROADCAST" (canal Updates) — mapped by
    /// `ConversationTypeMapper`. Only DIRECT carries `peer`.
    let conversationType: String
    let displayTitle: String?
    let displayAvatar: String?
    let peer: PeerInfoDTO?  // Only present for DIRECT conversations
    let lastActivityAt: String
    let messages: InboundMessageDTO?  // ✅ REUSE existing message DTO
    /// Optional by contract: "a missing field must never make the client fail".
    /// Required here, one conversation without it failed the whole page.
    let userState: UserConversationStateDTO?
    /// Disappearing messages: the conversation's timer in seconds, shared by
    /// every member (not part of `userState`); 0 = off.
    let disappearingMessagesSeconds: Int?
    let changeType: String  // "CREATED" or "UPDATED"
}

extension ChangedConversationDTO {
    /// B58 — un aperçu de dernier message illisible ne fait pas échouer la page.
    ///
    /// L'aperçu (`messages`) n'est qu'un raccourci : les messages arrivent par
    /// la synchronisation propre à chaque conversation. Le 2026-10-12, un
    /// aperçu sans `senderId` faisait échouer le décodage de toute la réponse,
    /// donc la synchronisation de toutes les conversations, à chaque lancement.
    /// La conversation est gardée sans aperçu, et le cas est journalisé.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        conversationId = try container.decode(String.self, forKey: .conversationId)
        conversationType = try container.decode(String.self, forKey: .conversationType)
        displayTitle = try container.decodeIfPresent(String.self, forKey: .displayTitle)
        displayAvatar = try container.decodeIfPresent(String.self, forKey: .displayAvatar)
        peer = try container.decodeIfPresent(PeerInfoDTO.self, forKey: .peer)
        lastActivityAt = try container.decode(String.self, forKey: .lastActivityAt)
        userState = try container.decodeIfPresent(UserConversationStateDTO.self, forKey: .userState)
        disappearingMessagesSeconds = try? container.decodeIfPresent(Int.self, forKey: .disappearingMessagesSeconds)
        changeType = try container.decode(String.self, forKey: .changeType)
        do {
            messages = try container.decodeIfPresent(InboundMessageDTO.self, forKey: .messages)
        } catch {
            messages = nil
            debugLog("unreadable last-message preview for \(conversationId) — kept without preview (B58): \(error)",
                     category: "sync")
        }
    }
}

// MARK: - User Conversation State

/// Per-user state of a conversation (sync contract). Every field is optional.
public struct UserConversationStateDTO: Codable {
    let pinned: Bool?
    /// UTC time `pinned` last became true; absent when not pinned. Pinned
    /// conversations sort by it, newest first, the same on every device.
    let pinnedAt: String?
    let archived: Bool?
    /// Mute active at the time of the answer. The server decides when a dated
    /// mute ends: the client never compares `muteUntil` with the phone's clock.
    let muted: Bool?
    /// End of the mute; absent with `muted: true` = mute without limit.
    let muteUntil: String?
    let lastReadMessageId: String?
    let unreadCount: Int?
}

// MARK: - Peer Info (for DIRECT conversations)

public struct PeerInfoDTO: Codable {
    let userId: String
    let displayName: String
    let avatarUrl: String?
    let phone: String?  // ✅ Optional - API doesn't always send this
    let nickname: String?
    let role: String?  // ✅ Optional - defensive parsing
}


// MARK: - Message Sync Response (Phase 2)

public struct MessageSyncResponseDTO: Codable {
    let success: Bool
    let data: MessageSyncDataDTO?
    let timestamp: String?
    /// Paging of `feed/sync` (contract v4): while true, ask again with `since = nextSince`. The contract
    /// does not say whether these sit here or in `data`: both are read.
    let hasMore: Bool?
    let nextSince: String?
    /// Page cursor while `hasMore` (sync contract, common rule): sent back with the same `since`.
    let nextCursor: String?
}

public struct MessageSyncDataDTO: Codable {
    let items: [TimelineItemDTO]  // Timeline-based structure
    let count: Int?
    let hasMore: Bool?
    let nextSince: String?
    let nextCursor: String?
}

// MARK: - Timeline Item

public struct TimelineItemDTO: Codable {
    let timelineId: String
    let type: String  // "MESSAGE", etc.
    let sortKey: Int64
    let occurredAt: String
    let itemKey: String
    let message: TimelineMessageDTO?  // The actual message data
}

// MARK: - Timeline Message (nested in timeline item)

public struct TimelineMessageDTO: Codable {
    let codeMessage: String  // Message ID
    let sortKey: Int?
    let senderId: String
    let senderName: String?
    let senderPhone: String?
    let senderAvatar: String?
    let content: String  // JSON string
    let typeMessage: String  // "TEXT", "IMAGE", etc.
    let status: String?  // "UNREAD", "READ", etc.
    let reply: String?
    let forwarded: Bool?
    let viewOnce: Bool?
    let isMoney: Bool?
    let transactionId: String?
    let isMessageSystem: Bool?
    /// `PRODUCT` or `STOREFRONT` on a business share (backend A5); absent otherwise.
    let commerceShare: String?
    let conversationSequence: Int?
    let forwardedMessageId: String?
    let encryptedContent: String?
    let encrypted: Bool?
    let sentAt: String
    let deleted: Bool?
    /// Disappearing messages: when the message disappears; absent when the timer was off.
    let expiresAt: WireTimestamp?
    let pinned: Bool?
    let starred: Bool?
    let reported: Bool?
    let deliveries: [MessageDeliveryDTO]?
    let reads: [MessageReadDTO]?
    /// MESSENGER-16.4 — every member has read / received it. In a group `status`
    /// is READ after one reader; these say whether everyone did.
    let readByAll: Bool?
    let deliveredToAll: Bool?
    /// MESSENGER-07.5 — a voice note's duration and levels (0–100), returned as sent.
    let mediaDurationMs: Int64?
    let waveform: [Int]?
    let reactions: [MessageReactionDTO]?
}

// MARK: - Supporting Message DTOs

public struct MessageDeliveryDTO: Codable {
    let userId: String?
    let deliveredAt: String?
}

public struct MessageReadDTO: Codable {
    let userId: String?
    let readAt: String?
}

public struct MessageReactionDTO: Codable {
    let userId: String?
    let reaction: String?
    let reactedAt: String?
}

// MARK: - Starred messages (MESSENGER-05.7)

/// `GET /api/v1/me/starred-messages`, latest first, paged by cursor.
///
/// Each item's `message` is not decoded: its shape is not documented, and the
/// message itself is read from this phone's store by `codeMessage`.
public struct StarredMessagesResponseDTO: Codable {
    let success: Bool?
    let data: [StarredMessageItemDTO]?
    let nextCursor: String?
    let hasMore: Bool?
}

public struct StarredMessageItemDTO: Codable {
    let conversationId: String?
    let codeMessage: String?
    let starredAt: String?
}
