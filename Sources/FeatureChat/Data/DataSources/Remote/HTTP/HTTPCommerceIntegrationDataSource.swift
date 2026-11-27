//
//  HTTPCommerceIntegrationDataSource.swift
//  FeatureChat
//
//  Integration commerce routes on the chat HTTP client.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

final class HTTPCommerceIntegrationDataSource: RemoteCommerceIntegrationDataSourceProtocol, Sendable {

    private typealias Endpoint = CommerceIntegrationEndpoints

    private let httpClient: APIClientProtocol

    init(httpClient: APIClientProtocol) {
        self.httpClient = httpClient
    }

    func providers() async throws -> CommerceProvidersDTO {
        try await payload(.providers)
    }

    func connection(businessId: String, provider: String) async throws -> CommerceConnectionDTO {
        try await payload(.connection(businessId: businessId, provider: provider))
    }

    // MARK: - Buyer catalog

    func storefrontProducts(businessId: String, provider: String, locationId: String,
                            limit: Int, cursor: String?, category: String?) async throws -> StorefrontProductsPageDTO {
        try await payload(.storefrontProducts(businessId: businessId, provider: provider, locationId: locationId,
                                              limit: limit, cursor: cursor, category: category))
    }

    func storefrontCategories(businessId: String, provider: String,
                              locationId: String) async throws -> StorefrontCategoriesDTO {
        try await payload(.storefrontCategories(businessId: businessId, provider: provider, locationId: locationId))
    }

    func storefrontProduct(businessId: String, provider: String, productRef: String,
                           locationId: String) async throws -> StorefrontProductDTO {
        try await payload(.storefrontProduct(businessId: businessId, provider: provider,
                                             productRef: productRef, locationId: locationId))
    }

    /// A read sent as `POST`: never a write.
    func offers(businessId: String, provider: String,
                _ request: StorefrontOffersRequest) async throws -> StorefrontOffersDTO {
        try await payload(.offers(businessId: businessId, provider: provider, request), isWrite: false)
    }

    // MARK: - Publication review

    func publications(businessId: String, provider: String, locationId: String,
                      limit: Int, cursor: String?) async throws -> CommerceCursorPageDTO<PublicationDTO> {
        try await payload(.publications(businessId: businessId, provider: provider, locationId: locationId,
                                        limit: limit, cursor: cursor))
    }

    func setPublication(businessId: String, provider: String, publicationRef: String,
                        _ request: PublicationVisibilityRequest) async throws -> PublicationDTO {
        try await payload(.setPublication(businessId: businessId, provider: provider,
                                          publicationRef: publicationRef, request))
    }

    // MARK: - Envelope

    private func payload<Payload: Decodable>(_ endpoint: Endpoint, isWrite: Bool? = nil) async throws -> Payload {
        try await BusinessErrorMapper.capture(isWrite: isWrite ?? (endpoint.method != .get)) {
            let response: ChatCoreAPIResponse<Payload> = try await httpClient.request(endpoint: endpoint)
            return try BusinessEnvelopeReader.payload(response)
        }
    }
}
