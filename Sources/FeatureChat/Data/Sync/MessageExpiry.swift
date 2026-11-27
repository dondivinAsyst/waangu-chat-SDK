//
//  MessageExpiry.swift
//  FeatureChat
//
//  Disappearing messages (contract delivered by Chat Core): every message sent
//  while a conversation's timer is on carries the server's `expiresAt`. Past
//  it, the message leaves this device by the same path as a message deleted
//  for everyone — content emptied, quotes of it emptied, received files
//  removed, the chat list preview moved back — and is not shown at all: an
//  expired message leaves no "This message was deleted" line, as on the server,
//  which answers it with `deleted: true`.
//
//  The client does not wait for that answer (contract §5): it removes the
//  message itself at `expiresAt`, the server's time, never one it computed.
//

import Foundation
import WaanguCoreKit

enum MessageExpiry {

    /// Past its `expiresAt`. Hidden from the thread and the preview from that
    /// moment, even before the sweep has emptied it.
    static func hasExpired(_ message: MessageModel, now: Date = Date()) -> Bool {
        guard let expiresAt = message.expiresAt else { return false }
        return expiresAt <= now
    }

    /// Removes every message whose time is up and that is still here.
    /// - Returns: how many messages were removed.
    @discardableResult
    static func removeExpiredMessages(
        now: Date = Date(),
        database: any DatabaseRepositoryProtocol,
        fieldCrypto: any FieldEncryptionServiceProtocol
    ) async -> Int {
        let query = QuerySpec(
            filter: FilterSpec(
                "expires_at <= %@ AND is_deleted == %@",
                .date(now),
                .bool(false)
            )
        )
        guard let due = try? await database.fetch(MessageModel.self, query: query), !due.isEmpty else {
            return 0
        }
        var conversations = Set<String>()
        for message in due {
            await expire(message, database: database, fieldCrypto: fieldCrypto, refreshPreview: false)
            conversations.insert(message.conversationId)
        }
        for conversationId in conversations {
            await ChatSyncDelegate.refreshConversationLastMessageAfterDelete(
                conversationId: conversationId,
                database: database,
                fieldCrypto: fieldCrypto
            )
        }
        debugLog("disappearing messages: \(due.count) expired message(s) removed", category: "sync")
        return due.count
    }

    /// Removes one message as expired: the delete-for-everyone steps, without
    /// the placeholder.
    static func expire(
        _ message: MessageModel,
        database: any DatabaseRepositoryProtocol,
        fieldCrypto: any FieldEncryptionServiceProtocol,
        refreshPreview: Bool = true
    ) async {
        // Files are found by the name the content carries: read it before emptying.
        let beforeExpiry = MessageModelMapper.toDomain(message, fieldCrypto: fieldCrypto)

        var expired = message
        expired.isDeleted = true
        expired.deletedAt = expired.deletedAt ?? expired.expiresAt ?? Date()
        expired.content = ChatSyncDelegate.redactedContent(of: message.content)
        expired.searchText = nil
        expired.updatedAt = Date()
        guard (try? await database.save(expired)) != nil else { return }

        // Contract answer 3: a reply quoting an expired message loses the quote,
        // as for a delete for everyone.
        await ChatSyncDelegate.redactQuotes(
            ofDeletedMessage: message.id,
            conversationId: message.conversationId,
            database: database
        )
        ChatRoomMessageMediaCleanup.deleteMediaFiles(for: beforeExpiry)

        if refreshPreview {
            await ChatSyncDelegate.refreshConversationLastMessageAfterDelete(
                conversationId: message.conversationId,
                database: database,
                fieldCrypto: fieldCrypto
            )
        }
    }
}
