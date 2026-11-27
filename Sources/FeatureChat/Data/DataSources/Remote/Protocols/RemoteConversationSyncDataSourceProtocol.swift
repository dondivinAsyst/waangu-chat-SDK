//
//  RemoteConversationSyncDataSourceProtocol.swift
//  FeatureChat
//
//  Protocol for remote conversation synchronization data source
//

import Foundation

public protocol RemoteConversationSyncDataSourceProtocol {
    /// Syncs conversations changed since the given date
    /// - Parameters:
    ///   - since: Optional date to fetch changes from (nil = all conversations)
    ///   - limit: Maximum number of conversations to fetch
    /// - Returns: Conversation sync response with changed conversations
    func syncConversations(since: Date?, limit: Int) async throws -> ConversationSyncResponseDTO

    /// The same call with the page cursor of the previous answer (`hasMore`), sent with the same
    /// `since`. A source that has no cursor ignores it.
    func syncConversations(since: Date?, limit: Int, cursor: String?) async throws -> ConversationSyncResponseDTO
    
    /// Syncs messages for a specific conversation
    /// - Parameters:
    ///   - conversationId: The conversation ID to sync messages for
    ///   - since: Optional date to fetch messages from (nil = all messages)
    ///   - limit: Maximum number of messages to fetch
    /// - Returns: Message sync response with messages
    func syncConversationMessages(conversationId: String, since: Date?, limit: Int) async throws -> MessageSyncResponseDTO

    /// The same call with the page cursor of the previous answer (`hasMore`), sent with the same
    /// `since`. A source that has no cursor ignores it.
    func syncConversationMessages(conversationId: String, since: Date?, limit: Int, cursor: String?) async throws -> MessageSyncResponseDTO

    /// Writes one change of the user's own state of a conversation (pin, archive, mute) on the
    /// server (sync contract, `userState`). Idempotent; the result comes back through the
    /// conversations sync.
    /// - Parameter conversationId: the server's id of the conversation.
    func changeConversationState(conversationId: String, _ change: ConversationStateChange) async throws

    /// Sets the conversation's disappearing-messages timer for every member (0 = off). The server
    /// refuses any other value than 0, 86400, 604800, 7776000 (400), and a group member who is not
    /// owner or admin (403); the refusal is thrown.
    /// - Parameter conversationId: the server's id of the conversation.
    func setDisappearingMessages(conversationId: String, seconds: Int) async throws

    /// The messages this account starred (MESSENGER-05.7), latest first.
    func starredMessages(cursor: String?, limit: Int) async throws -> StarredMessagesResponseDTO

    /// This account listened to a voice note (MESSENGER-07.4).
    /// - Parameter conversationId: the server's id of the conversation.
    func markVoicePlayed(codeMessage: String, conversationId: String) async throws
}

/// A state write the server did not take.
public enum ConversationStateWriteError: Error {
    /// The source has no way to reach the server (a local-only source, a test double).
    case unsupported
    /// The server answered `success: false`.
    case rejected(message: String?)
}

extension RemoteConversationSyncDataSourceProtocol {
    /// Default for a source written before the cursor existed: the cursor is ignored.
    public func syncConversations(since: Date?, limit: Int, cursor: String?) async throws -> ConversationSyncResponseDTO {
        try await syncConversations(since: since, limit: limit)
    }

    /// Default for a source with no server: the write is refused, never pretended.
    public func changeConversationState(conversationId: String, _ change: ConversationStateChange) async throws {
        throw ConversationStateWriteError.unsupported
    }

    /// Default for a source with no server: the write is refused, never pretended.
    public func setDisappearingMessages(conversationId: String, seconds: Int) async throws {
        throw ConversationStateWriteError.unsupported
    }

    /// Default for a source with no server: the write is refused, never pretended.
    public func markVoicePlayed(codeMessage: String, conversationId: String) async throws {
        throw ConversationStateWriteError.unsupported
    }

    /// Default for a source with no server: the read is refused, never pretended empty.
    public func starredMessages(cursor: String?, limit: Int) async throws -> StarredMessagesResponseDTO {
        throw ConversationStateWriteError.unsupported
    }

    /// Default for a source written before the cursor existed: the cursor is ignored.
    public func syncConversationMessages(conversationId: String, since: Date?, limit: Int, cursor: String?) async throws -> MessageSyncResponseDTO {
        try await syncConversationMessages(conversationId: conversationId, since: since, limit: limit)
    }
}
