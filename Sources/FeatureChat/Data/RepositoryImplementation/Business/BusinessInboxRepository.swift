//
//  BusinessInboxRepository.swift
//  FeatureChat
//
//  The team inbox in the local database. A row of this inbox is a `ConversationModel` of type
//  `.businessTeam`, with the business in `businessScopeId`: the personal inbox, its merge pass and its
//  peer lookups skip that type. Messages keep their real sender; the ones sent for the business are
//  flagged (`sentForBusiness`) and the room draws them on the business side.
//

import Foundation
import WaanguCoreKit

actor BusinessInboxRepository: BusinessInboxRepositoryProtocol {

    private let inbox: RemoteBusinessInboxDataSourceProtocol
    private let commerce: RemoteConversationCommerceDataSourceProtocol
    private let database: any DatabaseRepositoryProtocol
    private let fieldCrypto: any FieldEncryptionServiceProtocol
    private let logger: any AppLoggerProtocol
    private let localDiscussions: LocalDiscussionDataSourceProtocol

    /// Where the last conversation read stopped, per business. Kept in memory: a new launch reads
    /// from the start once, which is slower but never skips anything.
    private var conversationsSince: [String: Date] = [:]
    private var messagesSince: [String: Date] = [:]

    private static let pageSize = 50

    init(inbox: RemoteBusinessInboxDataSourceProtocol, commerce: RemoteConversationCommerceDataSourceProtocol,
         database: any DatabaseRepositoryProtocol, fieldCrypto: any FieldEncryptionServiceProtocol,
         logger: any AppLoggerProtocol, localDiscussions: LocalDiscussionDataSourceProtocol) {
        self.localDiscussions = localDiscussions
        self.inbox = inbox
        self.commerce = commerce
        self.database = database
        self.fieldCrypto = fieldCrypto
        self.logger = logger
    }

    // MARK: - Conversations

    func refreshConversations(businessId: String) async throws {
        let since = conversationsSince[businessId]
        var cursor: String?
        var newest: Date?
        while true {
            let response = try await inbox.syncConversations(
                businessId: businessId, since: since, limit: Self.pageSize, cursor: cursor)
            guard let data = response.data else { break }
            for changed in data.changedConversations {
                try await write(changed, businessId: businessId)
            }
            let more = response.hasMore ?? false
            if let next = response.nextCursor, more, !next.isEmpty, next != cursor {
                cursor = next          // same `since`, next page (contract v4)
                continue
            }
            // The position is final only once the last page is written.
            newest = data.nextSinceCursor.flatMap { ISO8601Timestamp.date(from: $0) }
                ?? ISO8601Timestamp.date(from: data.serverTime)
            break
        }
        if let newest { conversationsSince[businessId] = newest }
    }

    private func write(_ dto: ChangedConversationDTO, businessId: String) async throws {
        // A conversation already in the user's personal inbox (the merchant account itself) stays there.
        if let existing = try? await database.fetchOne(ConversationModel.self, id: dto.conversationId),
           existing.isPersonal {
            return
        }
        let activity = ISO8601Timestamp.date(from: dto.lastActivityAt) ?? Date()
        var preview: String?
        var previewType: MessageTypeModel?
        if let last = dto.messages, var message = MessageModelMapper.toModel(from: last, fieldCrypto: fieldCrypto) {
            message.conversationId = dto.conversationId
            previewType = message.type
            preview = fieldCrypto.encryptOptional(MessageModelMapper.buildLastMessagePreview(
                MessageModelMapper.toDomain(message, fieldCrypto: fieldCrypto)))
        }
        let conversation = ConversationModel(
            id: dto.conversationId,
            serverId: dto.conversationId,
            type: .businessTeam,
            title: PeerDisplayName.sanitizedOrNil(
                dto.displayTitle, identifiers: [dto.conversationId, dto.peer?.userId ?? ""]) ?? dto.peer?.displayName,
            avatarURL: dto.displayAvatar ?? dto.peer?.avatarUrl,
            lastMessageText: preview,
            lastMessageType: previewType,
            lastMessageAt: activity,
            businessScopeId: businessId,
            businessPeerId: dto.peer?.userId,
            createdAt: activity,
            updatedAt: Date())
        try await database.save(conversation)
        // The buyer is the peer, written the way the personal sync writes it: the list row and the
        // room find who is on the other side from this row.
        if let peer = dto.peer { try await savePeer(peer, conversationId: dto.conversationId) }
    }

    private func savePeer(_ peer: PeerInfoDTO, conversationId: String) async throws {
        let id = ChatDeterministicId.uuid(from: "\(conversationId)_\(peer.userId)")
        guard (try? await database.fetchOne(ConversationParticipantModel.self, id: id)) == nil else { return }
        try await database.save(ConversationParticipantModel(
            id: id, conversationId: conversationId, userId: peer.userId, contactId: nil,
            phone: peer.phone ?? "", role: .member,
            displayName: fieldCrypto.encrypt(PeerDisplayName.sanitized(
                peer.displayName, identifiers: [peer.userId, conversationId])),
            avatarURL: peer.avatarUrl, customColor: nil, joinedAt: Date(), addedByUserId: nil,
            leftAt: nil, removedByUserId: nil, leaveReason: nil, createdAt: Date(), updatedAt: Date()))
    }

    /// The rows of the team inbox, through the personal list's own item builder.
    func discussions(businessId: String) async -> [DiscussionChatItem] {
        (try? await localDiscussions.fetchBusinessDiscussions(businessId: businessId)) ?? []
    }

    // MARK: - Messages

    func refreshMessages(businessId: String, conversationId: String) async throws {
        guard let conversation = try? await database.fetchOne(ConversationModel.self, id: conversationId),
              !conversation.isPersonal, conversation.businessScopeId == businessId else { return }
        var since = messagesSince[conversationId]
        var seen = Set<String>()
        var finalPosition: Date?
        while true {
            let response = try await inbox.syncMessages(
                businessId: businessId, conversationId: conversationId, since: since, limit: Self.pageSize)
            guard let data = response.data else { break }
            for item in data.items where item.type == "MESSAGE" {
                guard let timeline = item.message, seen.insert(item.timelineId).inserted else { continue }
                // A commerce line is kept as a chat action, as the personal sync keeps it; any
                // other system record is not shown to the team.
                if timeline.isMessageSystem == true || timeline.typeMessage == "SYSTEM" {
                    try await saveCommerceLine(timeline, conversationId: conversationId)
                    continue
                }
                let inbound = DiscussionRepository.mapTimelineMessageToInbound(
                    timelineMessage: timeline, conversationId: conversationId)
                guard var model = MessageModelMapper.toModel(from: inbound, fieldCrypto: fieldCrypto) else { continue }
                model.conversationId = conversationId
                // Whoever is not the buyer speaks for the business. The sender stays the real one
                // (a colleague's reply is not mine); the flag puts it on the business side.
                if let peerId = conversation.businessPeerId, !peerId.isEmpty, model.senderId != peerId {
                    model.content.sentForBusiness = true
                }
                // Do not let a late server copy undo a local state that is already further on.
                if let existing = try? await database.fetchOne(MessageModel.self, id: model.id) {
                    model.createdAt = existing.createdAt
                }
                try await database.save(model)
            }
            let more = response.hasMore ?? data.hasMore ?? false
            if more, let text = response.nextSince ?? data.nextSince,
               let next = ISO8601Timestamp.date(from: text), next != since {
                since = next
                continue
            }
            finalPosition = response.timestamp.flatMap { ISO8601Timestamp.date(from: $0) }
            break
        }
        if let finalPosition { messagesSince[conversationId] = finalPosition }
    }

    private func saveCommerceLine(_ timeline: TimelineMessageDTO, conversationId: String) async throws {
        guard case .commerceOrder(let event) = ConversationSystemRecord.kind(content: timeline.content) else { return }
        let sentAt = ISO8601Timestamp.date(from: timeline.sentAt) ?? Date()
        let metadata = ConversationSystemRecord.commerceMetadata(event)
        try await database.save(ChatActionModel(
            id: timeline.codeMessage, conversationId: conversationId,
            actionType: ChatActionType.commerceOrder.rawValue, targetId: event.orderRequestId,
            performedBy: timeline.senderId,
            metadataJSON: (try? JSONEncoder().encode(metadata)).flatMap { String(data: $0, encoding: .utf8) },
            timestamp: sentAt))
    }

    // MARK: - Reply

    func reply(businessId: String, conversationId: String, codeMessage: String, text: String) async throws {
        // The optimistic copy: shown at once, replaced by the server's copy (same id) on the next read.
        let existing = try? await database.fetchOne(MessageModel.self, id: codeMessage)
        var model = existing ?? MessageModel(
            id: codeMessage, conversationId: conversationId,
            senderId: CurrentSessionInfo.shared.currentUid,
            senderName: fieldCrypto.encrypt(CurrentSessionInfo.shared.name), senderPhone: "",
            receiverId: "", type: .text, content: MessageContentModel(text: fieldCrypto.encrypt(text)),
            timestamp: Date(), deliveryStatus: .pending, isForwarded: false, isDeleted: false,
            isViewOnce: false, isStarred: false, createdAt: Date(), updatedAt: Date())
        model.content.sentForBusiness = true
        model.deliveryStatus = .pending
        try await database.save(model)
        do {
            try await BusinessErrorMapper.capture(isWrite: true) {
                try await commerce.replyAsBusiness(
                    businessId: businessId, conversationId: conversationId,
                    BusinessReplyRequest(codeMessage: codeMessage, content: text))
            }
            model.deliveryStatus = .sent
            try await database.save(model)
        } catch {
            model.deliveryStatus = .failed
            try? await database.save(model)
            throw error
        }
    }

    // MARK: - Writing to a business

    func markConversation(_ conversationId: String, writingTo business: BusinessSummary) async {
        do {
            guard var row = try await database.fetchOne(ConversationModel.self, id: conversationId),
                  row.isPersonal else { return }
            row.type = .business
            row.businessScopeId = business.id
            row.title = business.displayName
            if let logo = business.logoURL, !logo.isEmpty { row.avatarURL = logo }
            row.updatedAt = Date()
            try await database.save(row)
        } catch {
            await logger.log("Business conversation \(conversationId) not marked: \(error)", level: .error)
        }
    }

    // MARK: - Purge

    func purge(businessId: String) async {
        let rows = (try? await database.fetch(ConversationModel.self, query: nil)) ?? []
        for row in rows where !row.isPersonal && row.businessScopeId == businessId {
            try? await database.delete(ConversationModel.self, id: row.id)   // messages follow (cascade)
        }
        conversationsSince[businessId] = nil
    }
}
