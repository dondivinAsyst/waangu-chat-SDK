//
//  OrderTracking.swift
//  FeatureChat
//
//  Checkout, payment and tracking — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §5, §8.9.
//
//  Four states stay apart (§5): the Chat request (`OrderRequestStatus`), the order, the payment and
//  the delivery. The last three are Commerce's: they are kept as the server wrote them, because
//  their values "depend on the Commerce lifecycle".
//

import Foundation

public enum PaymentMethod: String, CaseIterable, Sendable {
    case mobileMoney = "MOBILE_MONEY"
    /// Settled at pickup.
    case cash = "CASH"
}

/// The order Commerce created from a confirmed request. The total is Commerce's: shown, never computed.
public struct OrderCheckout: Equatable, Hashable, Sendable {
    public let requestRef: String
    public let orderId: String?
    public let orderNumber: String?
    public let orderStatus: String?
    public let paymentStatus: String?
    public let deliveryStatus: String?
    public let total: CatalogPrice?

    public init(requestRef: String, orderId: String? = nil, orderNumber: String? = nil, orderStatus: String? = nil,
                paymentStatus: String? = nil, deliveryStatus: String? = nil, total: CatalogPrice? = nil) {
        self.requestRef = requestRef
        self.orderId = orderId
        self.orderNumber = orderNumber
        self.orderStatus = orderStatus
        self.paymentStatus = paymentStatus
        self.deliveryStatus = deliveryStatus
        self.total = total
    }
}

/// A payment intent and when it expires.
public struct PaymentIntent: Equatable, Hashable, Sendable {
    public let intentNumber: String?
    public let intentStatus: String?
    public let method: String?
    public let amount: CatalogPrice?
    public let expiresAt: String?

    public init(intentNumber: String? = nil, intentStatus: String? = nil, method: String? = nil,
                amount: CatalogPrice? = nil, expiresAt: String? = nil) {
        self.intentNumber = intentNumber
        self.intentStatus = intentStatus
        self.method = method
        self.amount = amount
        self.expiresAt = expiresAt
    }
}

/// A line at its final price.
public struct TrackingLine: Identifiable, Equatable, Hashable, Sendable {
    public let productRef: String
    public let title: String
    /// As received: the contract writes it as text here.
    public let quantity: String
    public let unitPrice: Decimal?
    public let lineTotal: Decimal?

    public var id: String { productRef }

    public init(productRef: String, title: String, quantity: String, unitPrice: Decimal?, lineTotal: Decimal?) {
        self.productRef = productRef
        self.title = title
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.lineTotal = lineTotal
    }
}

/// One refund, read-only.
public struct OrderRefund: Identifiable, Equatable, Hashable, Sendable {
    public let refundNumber: String
    public let status: String?
    public let type: String?
    public let amount: CatalogPrice?
    public let processedAt: String?

    public var id: String { refundNumber }

    public init(refundNumber: String, status: String? = nil, type: String? = nil, amount: CatalogPrice? = nil,
                processedAt: String? = nil) {
        self.refundNumber = refundNumber
        self.status = status
        self.type = type
        self.amount = amount
        self.processedAt = processedAt
    }
}

/// What tracking shows. `pickupCode` is only ever set on the buyer's own read.
public struct OrderTracking: Equatable, Hashable, Sendable {
    public let requestRef: String
    public let orderId: String?
    public let orderNumber: String?
    public let orderStatus: String?
    public let paymentStatus: String?
    public let deliveryStatus: String?
    public let total: CatalogPrice?
    public let currency: String?
    public let fulfillmentMode: String?
    /// Buyer's private detail only; always nil in a merchant view.
    public let pickupCode: String?
    public let readyForPickupAt: String?
    public let pickedUpAt: String?
    public let cancelledAt: String?
    public let subtotal: Decimal?
    public let discount: Decimal?
    public let tax: Decimal?
    public let lines: [TrackingLine]
    public let payment: PaymentIntent?
    public let refunds: [OrderRefund]
    public let receiptNumber: String?
    public let updatedAt: String?

    public init(requestRef: String, orderId: String? = nil, orderNumber: String? = nil, orderStatus: String? = nil,
                paymentStatus: String? = nil, deliveryStatus: String? = nil, total: CatalogPrice? = nil,
                currency: String? = nil, fulfillmentMode: String? = nil, pickupCode: String? = nil,
                readyForPickupAt: String? = nil, pickedUpAt: String? = nil, cancelledAt: String? = nil,
                subtotal: Decimal? = nil, discount: Decimal? = nil, tax: Decimal? = nil,
                lines: [TrackingLine] = [], payment: PaymentIntent? = nil, refunds: [OrderRefund] = [],
                receiptNumber: String? = nil, updatedAt: String? = nil) {
        self.requestRef = requestRef
        self.orderId = orderId
        self.orderNumber = orderNumber
        self.orderStatus = orderStatus
        self.paymentStatus = paymentStatus
        self.deliveryStatus = deliveryStatus
        self.total = total
        self.currency = currency
        self.fulfillmentMode = fulfillmentMode
        self.pickupCode = pickupCode
        self.readyForPickupAt = readyForPickupAt
        self.pickedUpAt = pickedUpAt
        self.cancelledAt = cancelledAt
        self.subtotal = subtotal
        self.discount = discount
        self.tax = tax
        self.lines = lines
        self.payment = payment
        self.refunds = refunds
        self.receiptNumber = receiptNumber
        self.updatedAt = updatedAt
    }
}

/// The spending cap the buyer accepts, sent as a decimal **string** (§5). The client never
/// computes a total: the buyer types the most they accept, and Commerce sets the real one.
public enum CheckoutRules {

    /// A positive decimal written with digits and at most one `.`, e.g. `30000` or `1500.50`.
    /// Returns the text to send, or nil when it is not one.
    public static func normalizedMaxTotal(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty,
              trimmed.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }),
              trimmed.filter({ $0 == "." }).count <= 1,
              !trimmed.hasPrefix("."), !trimmed.hasSuffix("."),
              let value = Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX")), value > 0
        else { return nil }
        return trimmed
    }

    /// A three-letter currency code, upper-cased.
    public static func normalizedCurrency(_ text: String) -> String? {
        let code = text.trimmingCharacters(in: .whitespaces).uppercased()
        return code.count == 3 && code.allSatisfy({ $0.isASCII && $0.isLetter }) ? code : nil
    }
}
