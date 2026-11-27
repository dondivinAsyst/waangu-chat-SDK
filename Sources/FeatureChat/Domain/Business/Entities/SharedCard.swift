//
//  SharedCard.swift
//  FeatureChat
//
//  What a shared message points to — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §4, §8.7.
//

import Foundation

/// Where a share points: a business, a place, a provider, and the product when it is one.
public struct SharedStorefrontRef: Equatable, Hashable, Sendable {
    public let businessId: String
    public let locationId: String
    /// Nil for a whole-catalog share.
    public let productRef: String?
    /// The provider Core returned: the catalog of this share is read through it.
    public let provider: String

    public init(businessId: String, locationId: String, productRef: String?, provider: String) {
        self.businessId = businessId
        self.locationId = locationId
        self.productRef = productRef
        self.provider = provider
    }
}

/// The card of a shared message, keyed by its `codeMessage` (`GET K/shared-products/{codeMessage}`).
public struct SharedCard: Equatable, Hashable, Sendable {
    public let storefront: SharedStorefrontRef
    /// Nil for a whole-catalog share: the screen then opens the place's catalog.
    public let product: CatalogProduct?

    public init(storefront: SharedStorefrontRef, product: CatalogProduct?) {
        self.storefront = storefront
        self.product = product
    }
}
