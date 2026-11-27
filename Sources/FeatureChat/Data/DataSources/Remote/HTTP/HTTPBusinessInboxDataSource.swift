//
//  HTTPBusinessInboxDataSource.swift
//  FeatureChat
//
//  Projection routes of the team inbox. The answers have the personal sync's shape, without the
//  Core envelope: they are read the way `HTTPConversationSyncDataSource` reads them.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

final class HTTPBusinessInboxDataSource: RemoteBusinessInboxDataSourceProtocol, Sendable {

    private let httpClient: APIClientProtocol

    init(httpClient: APIClientProtocol) {
        self.httpClient = httpClient
    }

    func syncConversations(businessId: String, since: Date?, limit: Int, cursor: String?) async throws
        -> ConversationSyncResponseDTO {
        try await BusinessErrorMapper.capture(isWrite: false) {
            try await httpClient.request(endpoint: BusinessInboxEndpoints.syncConversations(
                businessId: businessId, since: since, limit: limit, cursor: cursor))
        }
    }

    func syncMessages(businessId: String, conversationId: String, since: Date?, limit: Int) async throws
        -> MessageSyncResponseDTO {
        try await BusinessErrorMapper.capture(isWrite: false) {
            try await httpClient.request(endpoint: BusinessInboxEndpoints.syncMessages(
                businessId: businessId, conversationId: conversationId, since: since, limit: limit))
        }
    }
}
