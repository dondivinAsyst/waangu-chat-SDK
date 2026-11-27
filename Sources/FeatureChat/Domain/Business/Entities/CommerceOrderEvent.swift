//
//  CommerceOrderEvent.swift
//  FeatureChat
//
//  The system messages `COMMERCE_ORDER_CREATED`, `COMMERCE_ORDER_UPDATED` and
//  `COMMERCE_ORDER_REQUEST_DECIDED` —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §5, §8.11.
//

import Foundation

/// What the event carries. It is a **signal to read tracking again**, never the state itself: the
/// state shown comes from tracking, read with `orderRequestId` (contract §5).
public struct CommerceOrderEvent: Equatable, Hashable, Sendable {
    public enum Kind: String, Sendable {
        case created = "COMMERCE_ORDER_CREATED"
        case updated = "COMMERCE_ORDER_UPDATED"
        /// The merchant confirmed or cancelled a request (backend, 11 Nov). Handled like the others:
        /// a line in the thread, and a signal to read the request again.
        case decided = "COMMERCE_ORDER_REQUEST_DECIDED"
    }

    public let kind: Kind
    /// A readable line written by the server, shown as is.
    public let text: String
    public let orderRequestId: String
    public let orderNumber: String?
    public let orderStatus: String?
    public let paymentStatus: String?
    public let deliveryStatus: String?

    public init(kind: Kind, text: String, orderRequestId: String, orderNumber: String? = nil,
                orderStatus: String? = nil, paymentStatus: String? = nil, deliveryStatus: String? = nil) {
        self.kind = kind
        self.text = text
        self.orderRequestId = orderRequestId
        self.orderNumber = orderNumber
        self.orderStatus = orderStatus
        self.paymentStatus = paymentStatus
        self.deliveryStatus = deliveryStatus
    }
}

enum CommerceOrderEventParser {

    private struct Payload: Decodable {
        let text: String?
        let event: String?
        let orderRequestId: String?
        let orderNumber: String?
        let orderStatus: String?
        let paymentStatus: String?
        let deliveryStatus: String?
    }

    /// The `content` of a message is a JSON **string** (§8.11). Nil when it is not one of the two
    /// commerce events, or names no request to read.
    static func parse(_ content: String) -> CommerceOrderEvent? {
        guard content.contains("COMMERCE_ORDER_"),
              let data = content.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data),
              let raw = payload.event, let kind = CommerceOrderEvent.Kind(rawValue: raw),
              let requestId = payload.orderRequestId, !requestId.isEmpty
        else { return nil }
        return CommerceOrderEvent(
            kind: kind, text: payload.text ?? "", orderRequestId: requestId, orderNumber: payload.orderNumber,
            orderStatus: payload.orderStatus, paymentStatus: payload.paymentStatus,
            deliveryStatus: payload.deliveryStatus)
    }
}

/// Tells the open screens of an order that its request changed, so they read it again.
enum BusinessOrderEvents {
    static let name = Notification.Name("Business.orderRequestChanged")
    static let requestIdKey = "orderRequestId"

    static func post(orderRequestId: String) {
        NotificationCenter.default.post(name: name, object: nil, userInfo: [requestIdKey: orderRequestId])
    }
}
