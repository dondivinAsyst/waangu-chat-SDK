//
//  ConversationCommerceRepository.swift
//  FeatureChat
//
//  Remote-backed: the share and its card belong to Core, nothing is kept locally.
//

import Foundation
import WaanguCoreKit

actor ConversationCommerceRepository: ConversationCommerceRepositoryProtocol {

    private let remoteDataSource: RemoteConversationCommerceDataSourceProtocol
    private let logger: any AppLoggerProtocol

    init(remoteDataSource: RemoteConversationCommerceDataSourceProtocol, logger: any AppLoggerProtocol) {
        self.remoteDataSource = remoteDataSource
        self.logger = logger
    }

    func shareProduct(conversationId: String, businessId: String, locationId: String, provider: String,
                      productRef: String, codeMessage: String) async throws {
        try await run("shareProduct", isWrite: true) {
            try await remoteDataSource.shareProduct(conversationId: conversationId, ShareProductRequest(
                businessId: businessId, locationId: locationId, provider: provider,
                productRef: productRef, codeMessage: codeMessage))
        }
    }

    func shareStorefront(conversationId: String, businessId: String, locationId: String, provider: String,
                         codeMessage: String, text: String) async throws {
        try await run("shareStorefront", isWrite: true) {
            try await remoteDataSource.shareStorefront(conversationId: conversationId, ShareStorefrontRequest(
                businessId: businessId, locationId: locationId, provider: provider,
                codeMessage: codeMessage, text: text))
        }
    }

    func sharedCard(conversationId: String, codeMessage: String) async throws -> SharedCard {
        try await run("sharedCard") {
            CommerceMapper.toDomain(try await remoteDataSource.sharedProduct(
                conversationId: conversationId, codeMessage: codeMessage))
        }
    }

    // MARK: - Cart and order request

    func createCart(conversationId: String, sharedMessageId: String, clientRequestId: String) async throws -> OrderRequest {
        try await run("createCart", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.createCart(
                conversationId: conversationId,
                CreateCartRequest(sharedMessageId: sharedMessageId, clientRequestId: clientRequestId)))
        }
    }

    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequest? {
        try await run("draftCart") {
            try await remoteDataSource.draftCart(conversationId: conversationId, sharedMessageId: sharedMessageId)
                .map { CommerceMapper.toDomain($0) }
        }
    }

    func cart(conversationId: String, cartId: String) async throws -> OrderRequest {
        try await run("cart") {
            CommerceMapper.toDomain(try await remoteDataSource.cart(conversationId: conversationId, cartId: cartId))
        }
    }

    func updateCartItems(conversationId: String, cartId: String, expectedVersion: Int,
                         items: [CartLineInput]) async throws -> OrderRequest {
        try await run("updateCartItems", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.updateCartItems(
                conversationId: conversationId, cartId: cartId,
                UpdateCartItemsRequest(
                    expectedVersion: expectedVersion,
                    items: items.map { CartItemRequest(productRef: $0.productRef, quantity: $0.quantity) })))
        }
    }

    func submitCart(conversationId: String, cartId: String, expectedVersion: Int) async throws -> OrderRequest {
        try await run("submitCart", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.submitCart(
                conversationId: conversationId, cartId: cartId,
                ExpectedVersionRequest(expectedVersion: expectedVersion)))
        }
    }

    func order(conversationId: String, requestId: String) async throws -> OrderRequest {
        try await run("order") {
            CommerceMapper.toDomain(try await remoteDataSource.order(conversationId: conversationId, requestId: requestId))
        }
    }

    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequest {
        try await run("merchantOrder") {
            CommerceMapper.toDomain(try await remoteDataSource.merchantOrder(
                conversationId: conversationId, requestId: requestId))
        }
    }

    func businessIds(conversationId: String) async throws -> [String] {
        try await run("conversationBusinesses") {
            try await remoteDataSource.conversationBusinesses(conversationId: conversationId).businessIds ?? []
        }
    }

    func conversationId(withBusiness businessId: String) async throws -> String {
        try await run("writeToBusiness", isWrite: true) {
            try await remoteDataSource.writeToBusiness(businessId: businessId).conversationId
        }
    }

    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequest] {
        try await run("orders") {
            try await remoteDataSource.orders(conversationId: conversationId, limit: limit, offset: offset)
                .map { CommerceMapper.toDomain($0) }
        }
    }

    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequest] {
        try await run("merchantOrders") {
            try await remoteDataSource.merchantOrders(
                conversationId: conversationId, businessId: businessId, locationId: locationId,
                limit: limit, offset: offset).map { CommerceMapper.toDomain($0) }
        }
    }

    func decide(conversationId: String, requestId: String, expectedVersion: Int,
                decision: MerchantDecision) async throws -> OrderRequest {
        try await run("decide", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.decide(
                conversationId: conversationId, requestId: requestId,
                MerchantDecisionRequest(expectedVersion: expectedVersion, decision: decision.rawValue)))
        }
    }

    // MARK: - Checkout, payment, tracking

    func checkout(conversationId: String, requestId: String, currency: String, maxTotal: String) async throws -> OrderCheckout {
        try await run("checkout", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.checkout(
                conversationId: conversationId, requestId: requestId,
                CheckoutRequest(currency: currency, maxTotal: maxTotal)))
        }
    }

    func checkoutStatus(conversationId: String, requestId: String) async throws -> OrderCheckout {
        try await run("checkoutStatus") {
            CommerceMapper.toDomain(try await remoteDataSource.checkoutStatus(
                conversationId: conversationId, requestId: requestId))
        }
    }

    func choosePayment(conversationId: String, requestId: String, method: PaymentMethod) async throws -> PaymentIntent {
        try await run("choosePayment", isWrite: true) {
            CommerceMapper.toDomain(try await remoteDataSource.payment(
                conversationId: conversationId, requestId: requestId,
                PaymentMethodRequest(paymentMethod: method.rawValue)))
        }
    }

    func tracking(conversationId: String, requestId: String) async throws -> OrderTracking {
        try await run("tracking") {
            CommerceMapper.toDomain(try await remoteDataSource.tracking(
                conversationId: conversationId, requestId: requestId), forMerchant: false)
        }
    }

    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTracking {
        try await run("merchantTracking") {
            CommerceMapper.toDomain(try await remoteDataSource.merchantTracking(
                conversationId: conversationId, requestId: requestId), forMerchant: true)
        }
    }

    // MARK: - Statistics

    func commerceStatistics(businessId: String, locationId: String, from: String, to: String) async throws -> CommerceStatistics {
        try await run("commerceStatistics") {
            CommerceMapper.toDomain(try await remoteDataSource.commerceStatistics(
                businessId: businessId, locationId: locationId, from: from, to: to))
        }
    }

    private func run<T>(_ context: String, isWrite: Bool = false, _ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch {
            let mapped = BusinessErrorMapper.map(error, isWrite: isWrite)
            await logger.log("Conversation commerce \(context) failed: \(mapped)", level: .error)
            throw mapped
        }
    }
}
