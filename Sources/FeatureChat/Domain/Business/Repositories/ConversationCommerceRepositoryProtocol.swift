//
//  ConversationCommerceRepositoryProtocol.swift
//  FeatureChat
//
//  Commerce inside a conversation as the domain sees it (Core). Failures are `BusinessError`.
//  Grows with the commerce events phase.
//

import Foundation

protocol ConversationCommerceRepositoryProtocol: Sendable {

    // MARK: Sharing

    func shareProduct(conversationId: String, businessId: String, locationId: String, provider: String,
                      productRef: String, codeMessage: String) async throws
    func shareStorefront(conversationId: String, businessId: String, locationId: String, provider: String,
                         codeMessage: String, text: String) async throws

    /// Validates the card of a shared message before any commerce action is shown.
    func sharedCard(conversationId: String, codeMessage: String) async throws -> SharedCard

    // MARK: Cart and order request

    func createCart(conversationId: String, sharedMessageId: String, clientRequestId: String) async throws -> OrderRequest
    /// Nil when there is no draft.
    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequest?
    func cart(conversationId: String, cartId: String) async throws -> OrderRequest
    func updateCartItems(conversationId: String, cartId: String, expectedVersion: Int,
                         items: [CartLineInput]) async throws -> OrderRequest
    func submitCart(conversationId: String, cartId: String, expectedVersion: Int) async throws -> OrderRequest

    /// The buyer's request and the merchant's view of one.
    func order(conversationId: String, requestId: String) async throws -> OrderRequest
    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequest

    /// The ids of the businesses whose cards this conversation holds.
    func businessIds(conversationId: String) async throws -> [String]
    /// The conversation to write to a business in; the server creates it once and returns it again.
    func conversationId(withBusiness businessId: String) async throws -> String

    /// The requests of this conversation, newest page first by offset. Drafts are never returned.
    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequest]
    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequest]
    func decide(conversationId: String, requestId: String, expectedVersion: Int,
                decision: MerchantDecision) async throws -> OrderRequest

    // MARK: Checkout, payment, tracking

    func checkout(conversationId: String, requestId: String, currency: String, maxTotal: String) async throws -> OrderCheckout
    func checkoutStatus(conversationId: String, requestId: String) async throws -> OrderCheckout
    func choosePayment(conversationId: String, requestId: String, method: PaymentMethod) async throws -> PaymentIntent
    func tracking(conversationId: String, requestId: String) async throws -> OrderTracking
    /// The merchant's read: the pickup code is never part of it.
    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTracking

    // MARK: Statistics

    func commerceStatistics(businessId: String, locationId: String, from: String, to: String) async throws -> CommerceStatistics
}
