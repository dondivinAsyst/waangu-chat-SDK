//
//  OrderRequestListUseCases.swift
//  FeatureChat
//
//  The order requests of one conversation: the buyer's own, or those a business received.
//

import Foundation

/// One page of requests. The server sends no `hasMore`: a full page means there may be more.
struct OrderRequestPage: Equatable, Sendable {
    let items: [OrderRequest]
    let nextOffset: Int?
}

protocol OrderRequestListUseCasesProtocol: Sendable {
    static var pageSize: Int { get }
    func mine(conversationId: String, offset: Int) async throws -> OrderRequestPage
    func received(conversationId: String, businessId: String, locationId: String,
                  offset: Int) async throws -> OrderRequestPage
}

struct OrderRequestListUseCases: OrderRequestListUseCasesProtocol {

    static let pageSize = 20
    private let repository: any ConversationCommerceRepositoryProtocol

    init(repository: any ConversationCommerceRepositoryProtocol) {
        self.repository = repository
    }

    func mine(conversationId: String, offset: Int) async throws -> OrderRequestPage {
        let items = try await repository.orders(conversationId: conversationId, limit: Self.pageSize, offset: offset)
        return page(items, offset: offset)
    }

    func received(conversationId: String, businessId: String, locationId: String,
                  offset: Int) async throws -> OrderRequestPage {
        let items = try await repository.merchantOrders(
            conversationId: conversationId, businessId: businessId, locationId: locationId,
            limit: Self.pageSize, offset: offset)
        return page(items, offset: offset)
    }

    private func page(_ items: [OrderRequest], offset: Int) -> OrderRequestPage {
        OrderRequestPage(items: items, nextOffset: items.count >= Self.pageSize ? offset + items.count : nil)
    }
}
