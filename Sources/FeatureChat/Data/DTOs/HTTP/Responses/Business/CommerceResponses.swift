//
//  CommerceResponses.swift
//  FeatureChat
//
//  `data` of the Integration and Core commerce routes, inside
//  `ChatCoreAPIResponse` — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3–§6, §8.5–§8.11.
//  Amounts stay decimal strings here; mappers turn them into `Decimal`.
//  Dates stay ISO-8601 text: the shared decoder expects numeric dates.
//

import Foundation

// MARK: - Paging

/// Commerce paging: `{ items, nextCursor }`. Send `nextCursor` back as-is with
/// the same filters; stop at `null`.
public struct CommerceCursorPageDTO<Item: Decodable>: Decodable {
    public let items: [Item]?
    public let nextCursor: String?
}

// MARK: - Integration: catalog

/// `GET C/storefront/products` (§8.5).
public struct StorefrontProductsPageDTO: Decodable {
    public let contractVersion: Int?
    public let source: String?
    public let provider: String?
    public let connectionRevision: Int?
    public let items: [StorefrontProductDTO]?
    public let nextCursor: String?
    public let checkedAt: String?
}

/// A product as the catalog, the product sheet and a shared card show it.
/// Media can be missing (§3).
public struct StorefrontProductDTO: Decodable {
    public let productRef: String
    public let title: String?
    public let description: String?
    public let imageUrl: String?
    public let details: StorefrontProductDetailsDTO?
    /// Present on the product sheet.
    public let businessId: String?
    public let locationId: String?
    public let provider: String?
}

public struct StorefrontProductDetailsDTO: Decodable {
    public let sku: String?
    public let categoryCode: String?
    public let referencePrice: CommercePriceDTO?
    public let media: [StorefrontMediaDTO]?
}

public struct CommercePriceDTO: Decodable {
    public let amount: String?
    public let currency: String?
}

/// `kind` is `IMAGE` or `VIDEO`.
public struct StorefrontMediaDTO: Decodable {
    public let kind: String?
    public let url: String?
}

/// `GET C/storefront/categories` (§8.5).
public struct StorefrontCategoriesDTO: Decodable {
    public let businessId: String?
    public let provider: String?
    public let locationId: String?
    public let items: [StorefrontCategoryDTO]?
}

public struct StorefrontCategoryDTO: Decodable {
    public let code: String
    public let products: Int?
}

/// `POST C/storefront/offers` (§8.5). Prices are indicative and per unit.
public struct StorefrontOffersDTO: Decodable {
    public let businessId: String?
    public let provider: String?
    public let locationId: String?
    public let indicative: Bool?
    public let items: [ProductOfferDTO]?
    public let checkedAt: String?
}

/// Show `promotionalPrice` when present, else `price`. A null price means the
/// price is not provided; missing or stale availability stays unknown.
public struct ProductOfferDTO: Decodable {
    public let productRef: String
    public let currency: String?
    public let price: String?
    public let promotionalPrice: String?
    public let promotionName: String?
    public let inStock: Bool?
    public let availableQuantity: Int?
    public let observedAt: String?
}

// MARK: - Integration: providers

/// One provider of `GET /commerce/providers`: `code`, `implementedCapabilities`, `blockers` (§3).
/// The contract names the fields, not their types: a list of texts is read, and anything else
/// in them is ignored rather than failing the whole read.
public struct CommerceProviderDTO: Decodable {
    public let code: String
    public let displayName: String?
    public let implementedCapabilities: [String]
    public let blockers: [String]

    private enum CodingKeys: String, CodingKey { case code, displayName, implementedCapabilities, blockers }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(String.self, forKey: .code)
        displayName = try? container.decodeIfPresent(String.self, forKey: .displayName)
        implementedCapabilities = (try? container.decode([String].self, forKey: .implementedCapabilities)) ?? []
        blockers = (try? container.decode([String].self, forKey: .blockers)) ?? []
    }
}

/// The contract does not show the container of the providers list: a bare array and
/// `{ "items": [...] }` are both read.
public struct CommerceProvidersDTO: Decodable {
    public let providers: [CommerceProviderDTO]

    public init(from decoder: Decoder) throws {
        if let list = try? [CommerceProviderDTO](from: decoder) {
            providers = list
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        providers = try container.decodeIfPresent([CommerceProviderDTO].self, forKey: .items) ?? []
    }

    private enum CodingKeys: String, CodingKey { case items }
}

/// `GET C` — the connection of a business to one provider (backend B5). Read-only: the setup is
/// done by operations. `merchantId` and `locations` are technical and not read here.
public struct CommerceConnectionDTO: Decodable {
    public let id: String?
    public let businessId: String?
    public let provider: String?
    /// `PENDING_ACCESS`, `READY` or `DISABLED`.
    public let status: String?
    public let revision: Int?
    /// A past date means the connection is to be re-checked.
    public let verifiedUntil: String?
    public let verifiedCapabilities: [String]

    private enum CodingKeys: String, CodingKey {
        case id, businessId, provider, status, revision, verifiedUntil, verifiedCapabilities
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(String.self, forKey: .id)
        businessId = try? container.decodeIfPresent(String.self, forKey: .businessId)
        provider = try? container.decodeIfPresent(String.self, forKey: .provider)
        status = try? container.decodeIfPresent(String.self, forKey: .status)
        revision = try? container.decodeIfPresent(Int.self, forKey: .revision)
        verifiedUntil = try? container.decodeIfPresent(String.self, forKey: .verifiedUntil)
        verifiedCapabilities = (try? container.decode([String].self, forKey: .verifiedCapabilities)) ?? []
    }
}

// MARK: - Integration: publication review

/// One row of `GET C/publications` (§8.6), and the `PUT` result.
public struct PublicationDTO: Decodable {
    public let publicationRef: String
    public let productRef: String?
    public let title: String?
    public let visible: Bool?
}

// MARK: - Core: sharing

/// Where a shared card points. `productRef` is null for a whole-catalog share.
public struct StorefrontRefDTO: Decodable {
    public let businessId: String
    public let locationId: String
    public let productRef: String?
    public let provider: String
}

/// `GET K/shared-products/{codeMessage}` (§8.7). `product` is null for a
/// whole-catalog share.
public struct SharedProductDTO: Decodable {
    public let storefront: StorefrontRefDTO
    public let product: StorefrontProductDTO?
}

/// `GET K/businesses`: the businesses whose cards this conversation holds.
public struct ConversationBusinessesDTO: Decodable {
    public let businessIds: [String]?
}

/// `POST /businesses/{id}/conversations`: the conversation the customer writes to the business in.
public struct BusinessConversationDTO: Decodable {
    public let conversationId: String
    public let businessId: String?
}

// MARK: - Core: cart and order request

/// A cart, which is also the order request once submitted (§8.8). Keep `id`
/// for every following call. Status: `DRAFT`, `SUBMITTED`, `CONFIRMED`, `CANCELLED`.
public struct OrderRequestDTO: Decodable {
    public let id: String
    public let sharedMessageId: String?
    public let messageId: String?
    public let storefront: StorefrontRefDTO?
    public let status: String
    public let version: Int
    public let lines: [OrderRequestLineDTO]?
    public let updatedAt: String?
}

/// `title` is filled in by the server.
public struct OrderRequestLineDTO: Decodable {
    public let productRef: String
    public let quantity: Int
    public let title: String?
}

/// `GET K/carts?sharedMessageId=…`: `cart` is null or absent when there is no draft.
public struct DraftCartDTO: Decodable {
    public let cart: OrderRequestDTO?
}

// MARK: - Core: checkout, payment, tracking

/// `POST` / `GET K/orders/{id}/checkout` (§8.9). `requestRef` is the chat request `id`.
public struct CheckoutDTO: Decodable {
    public let requestRef: String
    public let orderId: String?
    public let orderNumber: String?
    public let orderStatus: String?
    public let paymentStatus: String?
    public let deliveryStatus: String?
    public let totalAmount: String?
    public let currency: String?
}

/// `POST K/orders/{id}/payment` (§8.9), and `payment` in tracking.
public struct PaymentIntentDTO: Decodable {
    public let intentNumber: String?
    public let intentStatus: String?
    public let paymentMethod: String?
    public let amount: String?
    public let currency: String?
    public let expiresAt: String?
}

/// `GET K/orders/{id}/tracking` and `GET K/merchant-orders/{id}/tracking` (§8.9).
/// The merchant response has no `pickupCode`.
public struct OrderTrackingDTO: Decodable {
    public let requestRef: String
    public let orderId: String?
    public let orderNumber: String?
    public let orderStatus: String?
    public let paymentStatus: String?
    public let deliveryStatus: String?
    public let totalAmount: String?
    public let currency: String?
    public let fulfillmentMode: String?
    public let pickupCode: String?
    public let readyForPickupAt: String?
    public let pickedUpAt: String?
    public let cancelledAt: String?
    public let subtotalAmount: String?
    public let discountAmount: String?
    public let taxAmount: String?
    public let createdAt: String?
    public let updatedAt: String?
    public let lines: [OrderTrackingLineDTO]?
    public let payment: PaymentIntentDTO?
    public let refunds: [OrderRefundDTO]?
    public let receiptNumber: String?
}

/// A line at its final price. The contract sends `quantity` as a string here
/// and as a number on cart lines, so both are accepted.
public struct OrderTrackingLineDTO: Decodable {
    public let productRef: String?
    public let title: String?
    public let quantity: String?
    public let unitPrice: String?
    public let lineTotal: String?

    private enum CodingKeys: String, CodingKey {
        case productRef, title, quantity, unitPrice, lineTotal
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        productRef = try container.decodeIfPresent(String.self, forKey: .productRef)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        unitPrice = try container.decodeIfPresent(String.self, forKey: .unitPrice)
        lineTotal = try container.decodeIfPresent(String.self, forKey: .lineTotal)
        if let text = try? container.decodeIfPresent(String.self, forKey: .quantity) {
            quantity = text
        } else if let number = try? container.decodeIfPresent(Int.self, forKey: .quantity) {
            quantity = String(number)
        } else {
            quantity = nil
        }
    }
}

/// One refund, read-only (§8.9).
public struct OrderRefundDTO: Decodable {
    public let refundNumber: String?
    public let refundStatus: String?
    public let refundType: String?
    public let refundAmount: String?
    public let currency: String?
    public let processedAt: String?
}

// MARK: - Core: statistics

/// `GET /v1/business-statistics/commerce` (§8.10). `cartToOrderRate` is a
/// ratio shown as a percentage; absent means it cannot be computed.
public struct CommerceStatisticsDTO: Decodable {
    public let from: String?
    public let to: String?
    public let productShares: Int?
    public let carts: Int?
    public let requestsByStatus: [String: Int]?
    public let commerceOrders: Int?
    public let cartToOrderRate: Double?
}
