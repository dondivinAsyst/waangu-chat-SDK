//
//  HTTPConversationSyncDataSource.swift
//  FeatureChat
//
//  HTTP implementation of conversation synchronization data source
//

import Foundation
import WaanguCoreKit

public final class HTTPConversationSyncDataSource: RemoteConversationSyncDataSourceProtocol {
    
    // MARK: - Properties
    
    private let apiClient: any APIClientProtocol
    
    // MARK: - Initialization
    
    public init(apiClient: any APIClientProtocol) {
        self.apiClient = apiClient
    }
    
    // MARK: - RemoteConversationSyncDataSourceProtocol
    
    public func syncConversations(since: Date?, limit: Int) async throws -> ConversationSyncResponseDTO {
        try await syncConversations(since: since, limit: limit, cursor: nil)
    }

    public func syncConversations(since: Date?, limit: Int, cursor: String?) async throws -> ConversationSyncResponseDTO {
        return try await apiClient.request(
            endpoint: ConversationSyncEndpoints.syncConversations(since: since, limit: limit, cursor: cursor)
        )
    }
    
    public func syncConversationMessages(conversationId: String, since: Date?, limit: Int) async throws -> MessageSyncResponseDTO {
        try await syncConversationMessages(conversationId: conversationId, since: since, limit: limit, cursor: nil)
    }

    public func syncConversationMessages(conversationId: String, since: Date?, limit: Int, cursor: String?) async throws -> MessageSyncResponseDTO {
        return try await apiClient.request(
            endpoint: ConversationSyncEndpoints.syncConversationMessages(
                conversationId: conversationId,
                since: since,
                limit: limit,
                cursor: cursor
            )
        )
    }

    public func changeConversationState(conversationId: String, _ change: ConversationStateChange) async throws {
        let response: ConversationStateChangeResponseDTO = try await apiClient.request(
            endpoint: ConversationStateEndpoints.change(conversationId: conversationId, change)
        )
        if response.success == false {
            throw ConversationStateWriteError.rejected(message: response.message)
        }
    }

    public func setDisappearingMessages(conversationId: String, seconds: Int) async throws {
        let response: ConversationStateChangeResponseDTO = try await apiClient.request(
            endpoint: ConversationStateEndpoints.disappearing(conversationId: conversationId, seconds: seconds)
        )
        if response.success == false {
            throw ConversationStateWriteError.rejected(message: response.message)
        }
    }

    public func starredMessages(cursor: String?, limit: Int) async throws -> StarredMessagesResponseDTO {
        try await apiClient.request(endpoint: ConversationSyncEndpoints.starredMessages(cursor: cursor, limit: limit))
    }

    public func markVoicePlayed(codeMessage: String, conversationId: String) async throws {
        let response: ConversationStateChangeResponseDTO = try await apiClient.request(
            endpoint: MessageCommandEndpoints.voicePlayed(codeMessage: codeMessage, conversationId: conversationId)
        )
        if response.success == false {
            throw ConversationStateWriteError.rejected(message: response.message)
        }
    }
}
