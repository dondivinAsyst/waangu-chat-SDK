//
//  ConversationStateEndpoints.swift
//  FeatureChat
//
//  Writes of the per-user state of a conversation (sync contract, `userState`).
//  Chat Core, under the user's session. Each call is idempotent and changes
//  only what it names; the new state comes back to every device through
//  `/me/conversations/sync`.
//
//  The contract writes these as `/api/v1/conversations/…`. The app does not
//  use that prefix for Chat Core routes: it uses `/chat-core/…`, the prefix of
//  the working conversation routes (`ConversationCommerceEndpoints`).
//
//    POST /chat-core/conversations/{id}/action/PIN | UNPIN | ARCHIVE | UNARCHIVE | UNMUTE
//    POST /chat-core/conversations/{id}/mute   body {} (no limit) or { "muteUntil": "…Z" }
//
//  And the conversation's own disappearing-messages timer (shared by every
//  member; owner or admin only in a group, 403 otherwise):
//
//    POST /chat-core/conversations/{id}/disappearing   body { "seconds": 0 | 86400 | 604800 | 7776000 }
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

/// One change of a conversation's per-user state.
public enum ConversationStateChange: Equatable, Sendable {
    case pin
    case unpin
    case archive
    case unarchive
    /// `until` nil = mute without limit.
    case mute(until: Date?)
    case unmute
}

enum ConversationStateEndpoints: APIEndpoint, EndpointPolicyProviding {

    /// `conversationId` is the server's id of the conversation.
    case change(conversationId: String, ConversationStateChange)
    /// The disappearing-messages timer, in seconds; 0 turns it off.
    case disappearing(conversationId: String, seconds: Int)

    /// The prefix of the app's working Chat Core conversation routes.
    static let prefix = "/chat-core"

    var path: String {
        switch self {
        case .change(let conversationId, let change):
            let base = "\(Self.prefix)/conversations/\(BusinessEndpointSupport.segment(conversationId))"
            switch change {
            case .pin:       return "\(base)/action/PIN"
            case .unpin:     return "\(base)/action/UNPIN"
            case .archive:   return "\(base)/action/ARCHIVE"
            case .unarchive: return "\(base)/action/UNARCHIVE"
            case .unmute:    return "\(base)/action/UNMUTE"
            case .mute:      return "\(base)/mute"
            }
        case .disappearing(let conversationId, _):
            return "\(Self.prefix)/conversations/\(BusinessEndpointSupport.segment(conversationId))/disappearing"
        }
    }

    var method: HTTPMethod { .post }

    var parameters: [String: Any]? {
        switch self {
        case .change(_, .mute(let until?)):
            return ["muteUntil": LenientISO8601.string(from: until)]
        case .disappearing(_, let seconds):
            return ["seconds": seconds]
        case .change:
            // No body. For a mute without limit the contract sends `{}`; the
            // HTTP client sends no body for empty parameters, which carries
            // the same meaning (no `muteUntil`).
            return nil
        }
    }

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

    var priority: RequestPriority { .high }

    var timeoutPolicy: EndpointTimeoutPolicy { .standard }

    /// The contract makes every one of these calls idempotent.
    var isIdempotent: Bool { true }

    var rateLimitPolicy: RateLimitPolicy { .relaxed }
}

/// The answer of a state write. Only success matters: the state itself comes
/// back through the conversations sync. Every field optional, so any JSON
/// object the server sends decodes.
public struct ConversationStateChangeResponseDTO: Codable {
    let success: Bool?
    let message: String?
}
