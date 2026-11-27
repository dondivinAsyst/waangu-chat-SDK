//
//  BusinessInboxEndpoints.swift
//  FeatureChat
//
//  The team inbox of a business — INTEGRATION-MOBILE-WEB-BUSINESS-4.md §4bis, Projection routes.
//  Same shape and paging as the personal `/api/v1/me/conversations/sync` and `…/feed/sync`.
//  `B = /api/v1/me/businesses/{businessId}`.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum BusinessInboxEndpoints {

    case syncConversations(businessId: String, since: Date?, limit: Int, cursor: String?)
    case syncMessages(businessId: String, conversationId: String, since: Date?, limit: Int)
}

extension BusinessInboxEndpoints: APIEndpoint {

    var path: String {
        let s = BusinessEndpointSupport.segment
        switch self {
        case .syncConversations(let b, _, _, _):
            return "/chat-core/me/businesses/\(s(b))/conversations/sync"
        case .syncMessages(let b, let c, _, _):
            return "/chat-core/me/businesses/\(s(b))/conversations/\(s(c))/feed/sync"
        }
    }

    var method: HTTPMethod { .get }

    var parameters: [String: Any]? {
        switch self {
        case .syncConversations(_, let since, let limit, let cursor):
            return BusinessEndpointSupport.query([
                "limit": limit,
                "since": since.map { ISO8601DateFormatter().string(from: $0) },
                "cursor": (cursor?.isEmpty == false) ? cursor : nil,
            ])
        case .syncMessages(_, _, let since, let limit):
            return BusinessEndpointSupport.query([
                "limit": limit,
                "since": since.map { ISO8601DateFormatter().string(from: $0) },
            ])
        }
    }

    var headers: [String: String]? { BusinessEndpointSupport.headers }
}

extension BusinessInboxEndpoints: EndpointPolicyProviding {

    var cachePolicy: EndpointCachePolicy { .noCache }
    var circuitBreakerProfile: CircuitBreakerProfile { .standard }
    var priority: RequestPriority { .medium }
    var timeoutPolicy: EndpointTimeoutPolicy { .standard }
    var isIdempotent: Bool { true }
    var rateLimitPolicy: RateLimitPolicy { .standard }
}

/// A `403` / `404` carries a reason in its body; the client hands it over.
extension BusinessInboxEndpoints: BusinessErrorEnvelopeEndpoint {}
