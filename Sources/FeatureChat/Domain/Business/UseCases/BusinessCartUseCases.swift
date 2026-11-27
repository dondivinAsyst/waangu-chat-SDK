//
//  BusinessCartUseCases.swift
//  FeatureChat
//
//  The buyer's cart and order request, and the merchant's decision on it.
//

import Foundation
import WaanguCoreKit

protocol BusinessCartUseCasesProtocol: Sendable {

    /// The draft of a shared message, or a new one: `GET` first, `POST` only when there is none.
    func openCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequest

    /// Reads the request again. A submitted one is read as an order, a draft as a cart.
    func reload(conversationId: String, request: OrderRequest) async throws -> OrderRequest

    /// Sends the **full** list with the current version. An item left out is removed; `[]` empties the draft.
    func setItems(conversationId: String, request: OrderRequest, items: [CartLineInput]) async throws -> OrderRequest

    func submit(conversationId: String, request: OrderRequest) async throws -> OrderRequest

    /// The buyer's own request, by id.
    func order(conversationId: String, requestId: String) async throws -> OrderRequest
    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequest
    func decide(conversationId: String, request: OrderRequest, decision: MerchantDecision) async throws -> OrderRequest
}

actor BusinessCartUseCases: BusinessCartUseCasesProtocol {

    private let repository: any ConversationCommerceRepositoryProtocol

    /// The `clientRequestId` of each cart creation still unconfirmed, by shared message. A retry
    /// after an uncertain failure reuses it (§4); it is dropped once the cart came back.
    private var pendingRequestIds: [String: String] = [:]

    init(repository: any ConversationCommerceRepositoryProtocol) {
        self.repository = repository
    }

    func openCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequest {
        if let draft = try await repository.draftCart(conversationId: conversationId, sharedMessageId: sharedMessageId) {
            pendingRequestIds[sharedMessageId] = nil
            return draft
        }
        let requestId = pendingRequestIds[sharedMessageId] ?? UUID().lowercasedString
        pendingRequestIds[sharedMessageId] = requestId
        do {
            let cart = try await repository.createCart(
                conversationId: conversationId, sharedMessageId: sharedMessageId, clientRequestId: requestId)
            pendingRequestIds[sharedMessageId] = nil
            return cart
        } catch let error as BusinessError {
            // A refusal is final; anything that may have reached the server keeps its id.
            switch error {
            case .invalidInput, .forbidden, .refused, .unavailable: pendingRequestIds[sharedMessageId] = nil
            default: break
            }
            throw error
        }
    }

    func reload(conversationId: String, request: OrderRequest) async throws -> OrderRequest {
        if request.isDraft {
            return try await repository.cart(conversationId: conversationId, cartId: request.id)
        }
        return try await repository.order(conversationId: conversationId, requestId: request.id)
    }

    func setItems(conversationId: String, request: OrderRequest, items: [CartLineInput]) async throws -> OrderRequest {
        guard request.isDraft else { throw BusinessError.invalidInput(field: "cartState") }
        guard CartRules.isValid(items) else { throw BusinessError.invalidInput(field: "cartItems") }
        return try await repository.updateCartItems(
            conversationId: conversationId, cartId: request.id, expectedVersion: request.version, items: items)
    }

    func submit(conversationId: String, request: OrderRequest) async throws -> OrderRequest {
        guard request.isDraft, !request.lines.isEmpty else { throw BusinessError.invalidInput(field: "cartState") }
        return try await repository.submitCart(
            conversationId: conversationId, cartId: request.id, expectedVersion: request.version)
    }

    func order(conversationId: String, requestId: String) async throws -> OrderRequest {
        try await repository.order(conversationId: conversationId, requestId: requestId)
    }

    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequest {
        try await repository.merchantOrder(conversationId: conversationId, requestId: requestId)
    }

    func decide(conversationId: String, request: OrderRequest, decision: MerchantDecision) async throws -> OrderRequest {
        guard request.status == .submitted else { throw BusinessError.invalidInput(field: "requestState") }
        return try await repository.decide(
            conversationId: conversationId, requestId: request.id, expectedVersion: request.version, decision: decision)
    }
}
