//
//  BusinessCheckoutUseCases.swift
//  FeatureChat
//
//  Turning a confirmed request into an order, paying it, and following it.
//

import Foundation

protocol BusinessCheckoutUseCasesProtocol: Sendable {

    /// The order of a request, or nil when Commerce has none yet (404).
    func existingCheckout(conversationId: String, requestId: String) async throws -> OrderCheckout?

    /// Only a confirmed request of its buyer. After an uncertain failure it asks Commerce whether
    /// the order exists, and only then sends the same body again (§7).
    func checkout(conversationId: String, request: OrderRequest, currency: String, maxTotal: String) async throws -> OrderCheckout

    func choosePayment(conversationId: String, requestId: String, method: PaymentMethod) async throws -> PaymentIntent
    func tracking(conversationId: String, requestId: String) async throws -> OrderTracking
    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTracking
}

final class BusinessCheckoutUseCases: BusinessCheckoutUseCasesProtocol {

    private let repository: any ConversationCommerceRepositoryProtocol

    init(repository: any ConversationCommerceRepositoryProtocol) {
        self.repository = repository
    }

    func existingCheckout(conversationId: String, requestId: String) async throws -> OrderCheckout? {
        do {
            return try await repository.checkoutStatus(conversationId: conversationId, requestId: requestId)
        } catch BusinessError.unavailable {
            return nil
        }
    }

    func checkout(conversationId: String, request: OrderRequest, currency: String, maxTotal: String) async throws -> OrderCheckout {
        guard request.status == .confirmed else { throw BusinessError.invalidInput(field: "requestState") }
        guard let code = CheckoutRules.normalizedCurrency(currency) else { throw BusinessError.invalidInput(field: "currency") }
        guard let cap = CheckoutRules.normalizedMaxTotal(maxTotal) else { throw BusinessError.invalidInput(field: "maxTotal") }

        do {
            return try await repository.checkout(
                conversationId: conversationId, requestId: request.id, currency: code, maxTotal: cap)
        } catch BusinessError.network(maybeDelivered: true) {
            // The answer was lost: the order may exist. Look before sending again.
            if let created = try await existingCheckout(conversationId: conversationId, requestId: request.id) {
                return created
            }
            // Not there: the same reference and the same body, once.
            return try await repository.checkout(
                conversationId: conversationId, requestId: request.id, currency: code, maxTotal: cap)
        }
    }

    func choosePayment(conversationId: String, requestId: String, method: PaymentMethod) async throws -> PaymentIntent {
        try await repository.choosePayment(conversationId: conversationId, requestId: requestId, method: method)
    }

    func tracking(conversationId: String, requestId: String) async throws -> OrderTracking {
        try await repository.tracking(conversationId: conversationId, requestId: requestId)
    }

    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTracking {
        try await repository.merchantTracking(conversationId: conversationId, requestId: requestId)
    }
}
