//
//  MessageCommandEndpoints.swift
//  FeatureChat
//
//  Message commands Core serves over REST only — no MQTT topic exists for them
//  (backend, 23 Nov 2026). Chat Core, under the user's session:
//
//    POST /chat-core/messages/{codeMessage}/played?conversationId=   (MESSENGER-07.4)
//
//  Other members get no live event for it: Core produces `MESSAGE_PLAYED`,
//  Realtime does not relay it, and it arrives through Projection (feed, sync).
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum MessageCommandEndpoints: APIEndpoint, EndpointPolicyProviding {

    /// This account listened to a voice note. The author's own playback does
    /// not count; a non-member is refused (403).
    case voicePlayed(codeMessage: String, conversationId: String)

    var path: String {
        switch self {
        // `conversationId` is a query parameter on a POST, so it rides in the
        // path: the client only builds a query string for GET.
        case .voicePlayed(let codeMessage, let conversationId):
            return "\(ConversationStateEndpoints.prefix)/messages/\(BusinessEndpointSupport.segment(codeMessage))/played"
                + "?conversationId=\(FileUploadEndpoints.queryValue(conversationId))"
        }
    }

    var method: HTTPMethod { .post }

    var parameters: [String: Any]? { nil }

    var headers: [String: String]? {
        [
            "X-Correlation-Id": CorrelationId().value,  // B59 — même règle que ChatFinanceEndpoints
            "accept": "application/json",
            "x-chat-session": CurrentSessionInfo.shared.sessionId,
            "Content-Type": "application/json"
        ]
    }

    // MARK: - EndpointPolicyProviding

    var cachePolicy: EndpointCachePolicy { .noCache }

    var circuitBreakerProfile: CircuitBreakerProfile { .standard }

    var priority: RequestPriority { .medium }

    var timeoutPolicy: EndpointTimeoutPolicy { .standard }

    /// Marking the same voice note played twice changes nothing.
    var isIdempotent: Bool { true }

    var rateLimitPolicy: RateLimitPolicy { .relaxed }
}
