// MARK: - FeatureChat/Data/Endpoints/HTTPChatSyncEndpoints.swift
//
// Module  : FeatureChat
// Rôle    : Endpoints de synchro du chat.
//           Même pattern que HTTPAuthEndpoints.

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

// MARK: - HTTPChatSyncEndpoints

public enum HTTPChatSyncEndpoints: APIEndpoint, EndpointPolicyProviding {

    case conversationMessages(conversationId: String, since: Date?, limit: Int)

    // MARK: - APIEndpoint

    public var path: String {
        switch self {
        // case .flushOutbox:
        //     return "/api/v1/chat/sync/outbox"
        // case .inboxSummary:
        //     return "/api/v1/chat/sync/inbox"
        case .conversationMessages(let convId, _, _):
            return "/chat-core/chat/sync/conversation/\(convId)/messages"
        }
    }

    public var method: HTTPMethod {
        switch self {
        case .conversationMessages: return .get
        }
    }

    public var parameters: [String: Any]? {
        switch self {
        case .conversationMessages(_, let since, let limit):
            var params: [String: Any] = ["limit": limit]
            if let since {
                params["since"] = ISO8601DateFormatter().string(from: since)
            }
            return params
        }
    }

    public var headers: [String: String]? {
        ["Content-Type": "application/json"]
    }

    // MARK: - EndpointPolicyProviding

    public var cachePolicy: EndpointCachePolicy {
        switch self {
        case .conversationMessages: return .noCache
        }
    }

    public var circuitBreakerProfile: CircuitBreakerProfile {
        switch self {
        case .conversationMessages: return .standard
        }
    }

    public var priority: RequestPriority {
        switch self {
        case .conversationMessages: return .high
        }
    }

    public var timeoutPolicy: EndpointTimeoutPolicy {
        switch self {
        case .conversationMessages: return .fast
        }
    }

    public var isIdempotent: Bool {
        true  // flush = idempotencyKey côté serveur, GET = toujours idempotent
    }

    public var rateLimitPolicy: RateLimitPolicy {
        switch self {
        case .conversationMessages: return .relaxed
        }
    }
}
