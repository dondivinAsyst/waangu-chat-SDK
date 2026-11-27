//
//  CatalogProduct.swift
//  FeatureChat
//
//  The buyer catalog and its offers — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3, §8.5.
//

import Foundation

/// An amount and its currency, exactly as Commerce wrote them. Never computed with on the
/// client: totals come from the order (contract §3).
public struct CatalogPrice: Equatable, Hashable, Sendable {
    public let amount: Decimal
    public let currency: String

    public init(amount: Decimal, currency: String) {
        self.amount = amount
        self.currency = currency
    }
}

public struct CatalogMedia: Equatable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case image, video, other }
    public let kind: Kind
    public let url: String

    public init(kind: Kind, url: String) {
        self.kind = kind
        self.url = url
    }
}

/// A product as the catalog and the product sheet show it. Media can be missing.
public struct CatalogProduct: Identifiable, Equatable, Hashable, Sendable {
    public let productRef: String
    public let title: String
    public let description: String?
    public let imageURL: String?
    public let sku: String?
    public let categoryCode: String?
    /// The reference price: not the price to pay (that is the offer, then the order).
    public let referencePrice: CatalogPrice?
    public let media: [CatalogMedia]

    public var id: String { productRef }

    public init(productRef: String, title: String, description: String? = nil, imageURL: String? = nil,
                sku: String? = nil, categoryCode: String? = nil, referencePrice: CatalogPrice? = nil,
                media: [CatalogMedia] = []) {
        self.productRef = productRef
        self.title = title
        self.description = description
        self.imageURL = imageURL
        self.sku = sku
        self.categoryCode = categoryCode
        self.referencePrice = referencePrice
        self.media = media
    }
}

/// A category of the catalog: its code and how many products it holds.
public struct CatalogCategory: Identifiable, Equatable, Hashable, Sendable {
    public let code: String
    public let productCount: Int

    public var id: String { code }

    public init(code: String, productCount: Int) {
        self.code = code
        self.productCount = productCount
    }
}

/// What the server knows about stock. Absent stays unknown: it is never read as "in stock".
public enum StockState: Equatable, Hashable, Sendable {
    case inStock(quantity: Int?)
    case outOfStock
    case unknown
}

/// The indicative price, promotion and availability of one product, per unit (§8.5).
public struct ProductOffer: Equatable, Hashable, Sendable {
    public let productRef: String
    public let currency: String?
    /// Nil means the price is not provided.
    public let price: Decimal?
    public let promotionalPrice: Decimal?
    public let promotionName: String?
    /// What the server said about stock when it was read. Read it through `stock(at:)`, which also
    /// treats an old observation as unknown.
    public let reportedStock: StockState
    public let observedAt: String?
    /// When the app received this offer: the reference for its age when `observedAt` is absent.
    public let readAt: Date

    /// An availability older than this is unknown (backend, 11 Nov): the server refuses Commerce data
    /// older than 60 s when it reads, so a fresh offer is current and an old one is not.
    public static let maxStockAge: TimeInterval = 60

    public init(productRef: String, currency: String?, price: Decimal?, promotionalPrice: Decimal? = nil,
                promotionName: String? = nil, stock: StockState = .unknown, observedAt: String? = nil,
                readAt: Date = Date()) {
        self.productRef = productRef
        self.currency = currency
        self.price = price
        self.promotionalPrice = promotionalPrice
        self.promotionName = promotionName
        self.reportedStock = stock
        self.observedAt = observedAt
        self.readAt = readAt
    }

    /// The availability at `now`: what the server reported, unless the observation is older than
    /// `maxStockAge`, then unknown. Never "in stock" by default.
    public func stock(at now: Date = Date()) -> StockState {
        let observed = Self.date(from: observedAt) ?? readAt
        return now.timeIntervalSince(observed) > Self.maxStockAge ? .unknown : reportedStock
    }

    private static func date(from text: String?) -> Date? {
        guard let text, !text.isEmpty else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: text) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: text)
    }

    /// The promotional price when there is one, else the price; nil when neither is provided.
    public var displayedPrice: CatalogPrice? {
        guard let currency, let amount = promotionalPrice ?? price else { return nil }
        return CatalogPrice(amount: amount, currency: currency)
    }

    /// The price to strike through, when a promotion applies.
    public var struckPrice: CatalogPrice? {
        guard let currency, promotionalPrice != nil, let price else { return nil }
        return CatalogPrice(amount: price, currency: currency)
    }
}
