//
//  OrderRequest.swift
//  FeatureChat
//
//  The cart and the order request it becomes — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §4, §8.8.
//

import Foundation

/// The state of the **Chat** request: `DRAFT`, `SUBMITTED`, then `CONFIRMED` or `CANCELLED`.
/// Kept apart from the order, payment and delivery states, which Commerce owns (§5).
public enum OrderRequestStatus: Equatable, Hashable, Sendable {
    case draft
    case submitted
    case confirmed
    case cancelled
    /// A state this client does not know: shown as received, no action offered.
    case other(String)

    public init(rawValue: String) {
        switch rawValue.uppercased() {
        case "DRAFT":     self = .draft
        case "SUBMITTED": self = .submitted
        case "CONFIRMED": self = .confirmed
        case "CANCELLED": self = .cancelled
        default:          self = .other(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .draft:            return "DRAFT"
        case .submitted:        return "SUBMITTED"
        case .confirmed:        return "CONFIRMED"
        case .cancelled:        return "CANCELLED"
        case .other(let raw):   return raw
        }
    }
}

/// One line of a cart. `title` is filled in by the server.
public struct OrderRequestLine: Identifiable, Equatable, Hashable, Sendable {
    public let productRef: String
    public let quantity: Int
    public let title: String

    public var id: String { productRef }

    public init(productRef: String, quantity: Int, title: String) {
        self.productRef = productRef
        self.quantity = quantity
        self.title = title
    }
}

/// A cart, which is also the order request once submitted. Keep `id` for every following call;
/// `version` goes back as `expectedVersion` on each write.
public struct OrderRequest: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let sharedMessageId: String?
    public let messageId: String?
    public let storefront: SharedStorefrontRef?
    public let status: OrderRequestStatus
    public let version: Int
    public let lines: [OrderRequestLine]
    public let updatedAt: String?

    public init(id: String, sharedMessageId: String? = nil, messageId: String? = nil,
                storefront: SharedStorefrontRef? = nil, status: OrderRequestStatus, version: Int,
                lines: [OrderRequestLine] = [], updatedAt: String? = nil) {
        self.id = id
        self.sharedMessageId = sharedMessageId
        self.messageId = messageId
        self.storefront = storefront
        self.status = status
        self.version = version
        self.lines = lines
        self.updatedAt = updatedAt
    }

    public var isDraft: Bool { status == .draft }
}

/// A line the buyer wants: the full list of these is what a cart write sends.
public struct CartLineInput: Equatable, Hashable, Sendable {
    public let productRef: String
    public let quantity: Int

    public init(productRef: String, quantity: Int) {
        self.productRef = productRef
        self.quantity = quantity
    }
}

/// What a merchant decides on a submitted request.
public enum MerchantDecision: String, Sendable {
    case confirmed = "CONFIRMED"
    case cancelled = "CANCELLED"
}

/// The limits of a cart write (contract §4).
public enum CartRules {
    public static let maxDistinctProducts = 20
    public static let quantityRange = 1...999

    /// `true` when the list can be sent: whole quantities from 1 to 999, distinct products, at most 20.
    /// An empty list is valid: it empties the draft.
    public static func isValid(_ items: [CartLineInput]) -> Bool {
        guard items.count <= maxDistinctProducts,
              Set(items.map(\.productRef)).count == items.count else { return false }
        return items.allSatisfy { quantityRange.contains($0.quantity) }
    }
}
