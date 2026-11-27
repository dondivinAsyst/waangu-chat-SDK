//
//  CommerceIntegrationEndpoints.swift
//  FeatureChat
//
//  Integration routes of Business V3 — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3, §6 (publication
//  review and the read-only connection status).
//  Prefix `/chat-core`, like `ChatFinanceEndpoints`.
//  `C = /businesses/{businessId}/commerce/connections/{provider}`.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum CommerceIntegrationEndpoints {

    case providers

    // MARK: Buyer catalog
    case storefrontProducts(businessId: String, provider: String, locationId: String,
                            limit: Int, cursor: String?, category: String?)
    case storefrontCategories(businessId: String, provider: String, locationId: String)
    case storefrontProduct(businessId: String, provider: String, productRef: String, locationId: String)
    case offers(businessId: String, provider: String, StorefrontOffersRequest)

    // MARK: Publication review
    case publications(businessId: String, provider: String, locationId: String, limit: Int, cursor: String?)
    case setPublication(businessId: String, provider: String, publicationRef: String,
                        PublicationVisibilityRequest)

    // MARK: Connection (read-only status: setup is up to operations, contract §6)
    case connection(businessId: String, provider: String)

    static let prefix = "/chat-core"
}

extension CommerceIntegrationEndpoints: APIEndpoint {

    var path: String { Self.prefix + route }

    private var route: String {
        let s = BusinessEndpointSupport.segment
        func connection(_ businessId: String, _ provider: String) -> String {
            "/businesses/\(s(businessId))/commerce/connections/\(s(provider))"
        }
        switch self {
        case .providers:
            return "/commerce/providers"
        case .storefrontProducts(let b, let p, _, _, _, _):
            return connection(b, p) + "/storefront/products"
        case .storefrontCategories(let b, let p, _):
            return connection(b, p) + "/storefront/categories"
        case .storefrontProduct(let b, let p, let productRef, _):
            return connection(b, p) + "/storefront/products/\(s(productRef))"
        case .offers(let b, let p, _):
            return connection(b, p) + "/storefront/offers"
        case .publications(let b, let p, _, _, _):
            return connection(b, p) + "/publications"
        case .setPublication(let b, let p, let publicationRef, _):
            return connection(b, p) + "/publications/\(s(publicationRef))"
        case .connection(let b, let p):
            return connection(b, p)
        }
    }

    var method: HTTPMethod {
        switch self {
        case .providers, .storefrontProducts, .storefrontCategories, .storefrontProduct,
             .publications, .connection:
            return .get
        case .offers:
            return .post
        case .setPublication:
            return .put
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .providers, .connection:
            return nil
        // First page: no `cursor` (§3). A new category restarts at the first page.
        case .storefrontProducts(_, _, let locationId, let limit, let cursor, let category):
            return BusinessEndpointSupport.query(
                ["locationId": locationId, "limit": limit, "cursor": cursor, "category": category])
        case .storefrontCategories(_, _, let locationId), .storefrontProduct(_, _, _, let locationId):
            return ["locationId": locationId]
        case .publications(_, _, let locationId, let limit, let cursor):
            return BusinessEndpointSupport.query(["locationId": locationId, "limit": limit, "cursor": cursor])
        case .offers(_, _, let request):                   return try? request.toDictionary()
        case .setPublication(_, _, _, let request):        return try? request.toDictionary()
        }
    }

    var headers: [String: String]? { BusinessEndpointSupport.headers }
}

extension CommerceIntegrationEndpoints: EndpointPolicyProviding {

    var cachePolicy: EndpointCachePolicy { .noCache }

    var circuitBreakerProfile: CircuitBreakerProfile { .standard }

    var priority: RequestPriority { .medium }

    var timeoutPolicy: EndpointTimeoutPolicy { .standard }

    /// Reads replay after a network failure, and so does the offers lookup,
    /// which is a read sent as `POST`. The publication write does not.
    var isIdempotent: Bool {
        if case .offers = self { return true }
        return method == .get
    }

    var rateLimitPolicy: RateLimitPolicy { .standard }
}

/// Refusals carry `error.code` in the body; the client hands it over instead of
/// turning it into a bare status (see `BusinessErrorEnvelopeEndpoint`).
extension CommerceIntegrationEndpoints: BusinessErrorEnvelopeEndpoint {}
