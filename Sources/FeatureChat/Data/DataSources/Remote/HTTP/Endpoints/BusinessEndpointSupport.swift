//
//  BusinessEndpointSupport.swift
//  FeatureChat
//
//  What the three Business V3 endpoint families share: path escaping and headers.
//

import Foundation
import WaanguCoreKit

enum BusinessEndpointSupport {

    /// An id placed in a path, escaped the way `ChatFinanceEndpoints` escapes its refs.
    static func segment(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
    }

    /// Session headers sent on every Business call (contract §1). `Authorization`
    /// is set by the HTTP client's auth middleware, as for every chat route.
    ///
    /// `Accept-Language` carries the app language: Core and Integration write
    /// refusal messages that the screens show as-is.
    static var headers: [String: String] {
        [
            "Accept-Language": CurrentSessionInfo.shared.languageCode,
            "Accept": "application/json",
            "Content-Type": "application/json",
            "x-chat-session": CurrentSessionInfo.shared.sessionId,
            "X-Correlation-Id": CorrelationId().value,
        ]
    }

    /// Query parameters with the unset ones left out.
    static func query(_ pairs: [String: Any?]) -> [String: Any]? {
        let kept = pairs.compactMapValues { $0 }
        return kept.isEmpty ? nil : kept
    }
}
