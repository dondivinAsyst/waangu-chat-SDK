//
//  CommerceRequests.swift
//  FeatureChat
//
//  Request bodies of the Integration and Core commerce routes —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3–§6, §8.5–§8.10.
//  Amounts are decimal strings, never `Double` (§5).
//

import Foundation

// MARK: - Integration: offers and publications

/// `POST C/storefront/offers`: 1 to 50 distinct products.
public struct StorefrontOffersRequest: Encodable, Sendable {
    public let locationId: String
    public let productRefs: [String]

    public init(locationId: String, productRefs: [String]) {
        self.locationId = locationId
        self.productRefs = productRefs
    }
}

/// `PUT C/publications/{publicationRef}`: show (`true`) or hide (`false`).
public struct PublicationVisibilityRequest: Encodable, Sendable {
    public let locationId: String
    public let visible: Bool

    public init(locationId: String, visible: Bool) {
        self.locationId = locationId
        self.visible = visible
    }
}

// MARK: - Core: sharing

/// `POST /businesses/{businessId}/conversations/{conversationId}/messages` (contract §4bis).
/// The same `codeMessage` goes again on a retry: the server keeps one message.
public struct BusinessReplyRequest: Encodable, Sendable {
    public let codeMessage: String
    public let content: String

    public init(codeMessage: String, content: String) {
        self.codeMessage = codeMessage
        self.content = content
    }
}

/// `POST K/products/share`. `codeMessage` is a new lowercase UUID; it becomes the card's id.
public struct ShareProductRequest: Encodable, Sendable {
    public let businessId: String
    public let locationId: String
    public let provider: String
    public let productRef: String
    public let codeMessage: String

    public init(businessId: String, locationId: String, provider: String,
                productRef: String, codeMessage: String) {
        self.businessId = businessId
        self.locationId = locationId
        self.provider = provider
        self.productRef = productRef
        self.codeMessage = codeMessage
    }
}

/// `POST K/storefront/share`: the whole catalog of a location.
public struct ShareStorefrontRequest: Encodable, Sendable {
    public let businessId: String
    public let locationId: String
    public let provider: String
    public let codeMessage: String
    public let text: String

    public init(businessId: String, locationId: String, provider: String,
                codeMessage: String, text: String) {
        self.businessId = businessId
        self.locationId = locationId
        self.provider = provider
        self.codeMessage = codeMessage
        self.text = text
    }
}

// MARK: - Core: cart and order request

/// `POST K/carts`. Keep the same `clientRequestId` when retrying.
public struct CreateCartRequest: Encodable, Sendable {
    public let sharedMessageId: String
    public let clientRequestId: String

    public init(sharedMessageId: String, clientRequestId: String) {
        self.sharedMessageId = sharedMessageId
        self.clientRequestId = clientRequestId
    }
}

/// One line of `PUT K/carts/{id}/items`. Quantity is a whole number from 1 to 999.
public struct CartItemRequest: Encodable, Sendable {
    public let productRef: String
    public let quantity: Int

    public init(productRef: String, quantity: Int) {
        self.productRef = productRef
        self.quantity = quantity
    }
}

/// `PUT K/carts/{id}/items`: the **full** list. An item left out is removed;
/// `items: []` empties the draft. At most 20 distinct products.
public struct UpdateCartItemsRequest: Encodable, Sendable {
    public let expectedVersion: Int
    public let items: [CartItemRequest]

    public init(expectedVersion: Int, items: [CartItemRequest]) {
        self.expectedVersion = expectedVersion
        self.items = items
    }
}

/// `POST K/carts/{id}/submit`: `{"expectedVersion":1}`.
public struct ExpectedVersionRequest: Encodable, Sendable {
    public let expectedVersion: Int
    public init(expectedVersion: Int) { self.expectedVersion = expectedVersion }
}

/// `PUT K/merchant-orders/{id}/decision`: `CONFIRMED` or `CANCELLED`.
public struct MerchantDecisionRequest: Encodable, Sendable {
    public let expectedVersion: Int
    public let decision: String

    public init(expectedVersion: Int, decision: String) {
        self.expectedVersion = expectedVersion
        self.decision = decision
    }
}

// MARK: - Core: checkout and payment

/// `POST K/orders/{id}/checkout`. `maxTotal` is a decimal string. A retry
/// reuses the same `id` and the same body.
public struct CheckoutRequest: Encodable, Sendable {
    public let currency: String
    public let maxTotal: String

    public init(currency: String, maxTotal: String) {
        self.currency = currency
        self.maxTotal = maxTotal
    }
}

/// `POST K/orders/{id}/payment`: `MOBILE_MONEY` or `CASH`.
public struct PaymentMethodRequest: Encodable, Sendable {
    public let paymentMethod: String
    public init(paymentMethod: String) { self.paymentMethod = paymentMethod }
}
