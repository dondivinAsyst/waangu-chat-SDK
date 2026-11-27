//
//  HTTPConversationCommerceDataSource.swift
//  FeatureChat
//
//  Core commerce routes on the chat HTTP client.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

final class HTTPConversationCommerceDataSource: RemoteConversationCommerceDataSourceProtocol, Sendable {

    private typealias Endpoint = ConversationCommerceEndpoints

    private let httpClient: APIClientProtocol

    init(httpClient: APIClientProtocol) {
        self.httpClient = httpClient
    }

    // MARK: - Sharing

    func shareProduct(conversationId: String, _ request: ShareProductRequest) async throws {
        try await acknowledge(.shareProduct(conversationId: conversationId, request))
    }

    func shareStorefront(conversationId: String, _ request: ShareStorefrontRequest) async throws {
        try await acknowledge(.shareStorefront(conversationId: conversationId, request))
    }

    func sharedProduct(conversationId: String, codeMessage: String) async throws -> SharedProductDTO {
        try await payload(.sharedProduct(conversationId: conversationId, codeMessage: codeMessage))
    }

    // MARK: - Cart and order request

    func createCart(conversationId: String, _ request: CreateCartRequest) async throws -> OrderRequestDTO {
        try await payload(.createCart(conversationId: conversationId, request))
    }

    /// Nil when there is no draft (`cart` null or absent).
    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequestDTO? {
        let draft: DraftCartDTO = try await payload(.draftCart(conversationId: conversationId,
                                                              sharedMessageId: sharedMessageId))
        return draft.cart
    }

    func cart(conversationId: String, cartId: String) async throws -> OrderRequestDTO {
        try await payload(.cart(conversationId: conversationId, cartId: cartId))
    }

    func updateCartItems(conversationId: String, cartId: String,
                         _ request: UpdateCartItemsRequest) async throws -> OrderRequestDTO {
        try await payload(.updateCartItems(conversationId: conversationId, cartId: cartId, request))
    }

    func submitCart(conversationId: String, cartId: String,
                    _ request: ExpectedVersionRequest) async throws -> OrderRequestDTO {
        try await payload(.submitCart(conversationId: conversationId, cartId: cartId, request))
    }

    func order(conversationId: String, requestId: String) async throws -> OrderRequestDTO {
        try await payload(.order(conversationId: conversationId, requestId: requestId))
    }

    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequestDTO {
        try await payload(.merchantOrder(conversationId: conversationId, requestId: requestId))
    }

    func conversationBusinesses(conversationId: String) async throws -> ConversationBusinessesDTO {
        try await payload(.conversationBusinesses(conversationId: conversationId))
    }

    func writeToBusiness(businessId: String) async throws -> BusinessConversationDTO {
        try await payload(.writeToBusiness(businessId: businessId))
    }

    func replyAsBusiness(businessId: String, conversationId: String, _ request: BusinessReplyRequest) async throws {
        try await acknowledge(.replyAsBusiness(businessId: businessId, conversationId: conversationId, request))
    }

    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequestDTO] {
        try await payload(.orders(conversationId: conversationId, limit: limit, offset: offset))
    }

    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequestDTO] {
        try await payload(.merchantOrders(conversationId: conversationId, businessId: businessId,
                                          locationId: locationId, limit: limit, offset: offset))
    }

    func decide(conversationId: String, requestId: String,
                _ request: MerchantDecisionRequest) async throws -> OrderRequestDTO {
        try await payload(.decide(conversationId: conversationId, requestId: requestId, request))
    }

    // MARK: - Checkout, payment, tracking

    func checkout(conversationId: String, requestId: String, _ request: CheckoutRequest) async throws -> CheckoutDTO {
        try await payload(.checkout(conversationId: conversationId, requestId: requestId, request))
    }

    func checkoutStatus(conversationId: String, requestId: String) async throws -> CheckoutDTO {
        try await payload(.checkoutStatus(conversationId: conversationId, requestId: requestId))
    }

    func payment(conversationId: String, requestId: String,
                 _ request: PaymentMethodRequest) async throws -> PaymentIntentDTO {
        try await payload(.payment(conversationId: conversationId, requestId: requestId, request))
    }

    func tracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO {
        try await payload(.tracking(conversationId: conversationId, requestId: requestId))
    }

    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO {
        try await payload(.merchantTracking(conversationId: conversationId, requestId: requestId))
    }

    // MARK: - Statistics

    func commerceStatistics(businessId: String, locationId: String,
                            from: String, to: String) async throws -> CommerceStatisticsDTO {
        try await payload(.commerceStatistics(businessId: businessId, locationId: locationId, from: from, to: to))
    }

    // MARK: - Envelope

    private func payload<Payload: Decodable>(_ endpoint: Endpoint) async throws -> Payload {
        try await BusinessErrorMapper.capture(isWrite: endpoint.method != .get) {
            let response: ChatCoreAPIResponse<Payload> = try await httpClient.request(endpoint: endpoint)
            return try BusinessEnvelopeReader.payload(response)
        }
    }

    private func acknowledge(_ endpoint: Endpoint) async throws {
        try await BusinessErrorMapper.capture(isWrite: true) {
            let response: ChatCoreAPIResponse<JSONValue> = try await httpClient.request(endpoint: endpoint)
            try BusinessEnvelopeReader.acknowledge(response)
        }
    }
}
