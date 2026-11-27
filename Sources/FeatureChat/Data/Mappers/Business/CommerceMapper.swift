//
//  CommerceMapper.swift
//  FeatureChat
//
//  Integration commerce DTOs → domain entities.
//

import Foundation

enum CommerceMapper {

    static func toDomain(_ dto: CommerceProviderDTO) -> CommerceProvider? {
        guard !dto.code.isEmpty else { return nil }
        return CommerceProvider(code: dto.code, displayName: dto.displayName,
                                capabilities: dto.implementedCapabilities, blockers: dto.blockers)
    }

    static func toDomain(_ dto: CommerceConnectionDTO, provider: String) -> CommerceConnection {
        let until = dto.verifiedUntil.flatMap { text -> Date? in
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = fractional.date(from: text) { return date }
            let plain = ISO8601DateFormatter()
            plain.formatOptions = [.withInternetDateTime]
            return plain.date(from: text)
        }
        return CommerceConnection(
            provider: dto.provider ?? provider, status: .init(rawValue: dto.status ?? ""),
            verifiedUntil: until, verifiedCapabilities: dto.verifiedCapabilities)
    }

    /// Nil without a `publicationRef`: such a row cannot be shown or hidden.
    static func toDomain(_ dto: PublicationDTO) -> CommercePublication? {
        guard !dto.publicationRef.isEmpty else { return nil }
        return CommercePublication(
            publicationRef: dto.publicationRef, productRef: dto.productRef,
            title: dto.title ?? "", isVisible: dto.visible ?? false)
    }

    // MARK: - Catalog

    /// A decimal text as Commerce writes it (`"2500"`). Nil when it is not one: a price that
    /// cannot be read is "not provided", never zero.
    static func decimal(_ text: String?) -> Decimal? {
        guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    static func price(_ dto: CommercePriceDTO?) -> CatalogPrice? {
        guard let dto, let amount = decimal(dto.amount), let currency = dto.currency, !currency.isEmpty else { return nil }
        return CatalogPrice(amount: amount, currency: currency)
    }

    static func toDomain(_ dto: StorefrontProductDTO) -> CatalogProduct? {
        guard !dto.productRef.isEmpty else { return nil }
        let media = (dto.details?.media ?? []).compactMap { item -> CatalogMedia? in
            guard let url = item.url, !url.isEmpty else { return nil }
            switch item.kind?.uppercased() {
            case "IMAGE": return CatalogMedia(kind: .image, url: url)
            case "VIDEO": return CatalogMedia(kind: .video, url: url)
            default:      return CatalogMedia(kind: .other, url: url)
            }
        }
        return CatalogProduct(
            productRef: dto.productRef, title: dto.title ?? "", description: dto.description,
            imageURL: dto.imageUrl, sku: dto.details?.sku, categoryCode: dto.details?.categoryCode,
            referencePrice: price(dto.details?.referencePrice), media: media)
    }

    static func toDomain(_ dto: StorefrontCategoryDTO) -> CatalogCategory? {
        guard !dto.code.isEmpty else { return nil }
        return CatalogCategory(code: dto.code, productCount: dto.products ?? 0)
    }

    /// `inStock` absent means unknown, never "in stock" (§3).
    static func toDomain(_ dto: ProductOfferDTO) -> ProductOffer? {
        guard !dto.productRef.isEmpty else { return nil }
        let stock: StockState
        switch dto.inStock {
        case .some(true):  stock = .inStock(quantity: dto.availableQuantity)
        case .some(false): stock = .outOfStock
        case .none:        stock = .unknown
        }
        return ProductOffer(
            productRef: dto.productRef, currency: dto.currency, price: decimal(dto.price),
            promotionalPrice: decimal(dto.promotionalPrice), promotionName: dto.promotionName,
            stock: stock, observedAt: dto.observedAt)
    }

    // MARK: - Shared cards

    static func toDomain(_ dto: SharedProductDTO) -> SharedCard {
        SharedCard(
            storefront: SharedStorefrontRef(
                businessId: dto.storefront.businessId, locationId: dto.storefront.locationId,
                productRef: dto.storefront.productRef, provider: dto.storefront.provider),
            // A whole-catalog share carries no product.
            product: dto.product.flatMap(toDomain))
    }

    // MARK: - Cart and order request

    static func toDomain(_ dto: OrderRequestDTO) -> OrderRequest {
        OrderRequest(
            id: dto.id, sharedMessageId: dto.sharedMessageId, messageId: dto.messageId,
            storefront: dto.storefront.map {
                SharedStorefrontRef(businessId: $0.businessId, locationId: $0.locationId,
                                    productRef: $0.productRef, provider: $0.provider)
            },
            status: OrderRequestStatus(rawValue: dto.status), version: dto.version,
            lines: (dto.lines ?? []).map {
                OrderRequestLine(productRef: $0.productRef, quantity: $0.quantity, title: $0.title ?? "")
            },
            updatedAt: dto.updatedAt)
    }

    // MARK: - Checkout, payment, tracking

    private static func amount(_ text: String?, _ currency: String?) -> CatalogPrice? {
        guard let value = decimal(text), let currency, !currency.isEmpty else { return nil }
        return CatalogPrice(amount: value, currency: currency)
    }

    static func toDomain(_ dto: CheckoutDTO) -> OrderCheckout {
        OrderCheckout(
            requestRef: dto.requestRef, orderId: dto.orderId, orderNumber: dto.orderNumber,
            orderStatus: dto.orderStatus, paymentStatus: dto.paymentStatus, deliveryStatus: dto.deliveryStatus,
            total: amount(dto.totalAmount, dto.currency))
    }

    static func toDomain(_ dto: PaymentIntentDTO) -> PaymentIntent {
        PaymentIntent(intentNumber: dto.intentNumber, intentStatus: dto.intentStatus, method: dto.paymentMethod,
                      amount: amount(dto.amount, dto.currency), expiresAt: dto.expiresAt)
    }

    /// - Parameter forMerchant: drops `pickupCode` even if the server sent one: it belongs to the
    ///   buyer's private detail only (§5).
    static func toDomain(_ dto: OrderTrackingDTO, forMerchant: Bool) -> OrderTracking {
        OrderTracking(
            requestRef: dto.requestRef, orderId: dto.orderId, orderNumber: dto.orderNumber,
            orderStatus: dto.orderStatus, paymentStatus: dto.paymentStatus, deliveryStatus: dto.deliveryStatus,
            total: amount(dto.totalAmount, dto.currency), currency: dto.currency,
            fulfillmentMode: dto.fulfillmentMode, pickupCode: forMerchant ? nil : dto.pickupCode,
            readyForPickupAt: dto.readyForPickupAt, pickedUpAt: dto.pickedUpAt, cancelledAt: dto.cancelledAt,
            subtotal: decimal(dto.subtotalAmount), discount: decimal(dto.discountAmount), tax: decimal(dto.taxAmount),
            lines: (dto.lines ?? []).compactMap { line in
                guard let ref = line.productRef, !ref.isEmpty else { return nil }
                return TrackingLine(productRef: ref, title: line.title ?? "", quantity: line.quantity ?? "",
                                    unitPrice: decimal(line.unitPrice), lineTotal: decimal(line.lineTotal))
            },
            payment: dto.payment.map(toDomain),
            refunds: (dto.refunds ?? []).compactMap { refund in
                guard let number = refund.refundNumber, !number.isEmpty else { return nil }
                return OrderRefund(refundNumber: number, status: refund.refundStatus, type: refund.refundType,
                                   amount: amount(refund.refundAmount, refund.currency), processedAt: refund.processedAt)
            },
            receiptNumber: dto.receiptNumber, updatedAt: dto.updatedAt)
    }

    // MARK: - Statistics

    static func toDomain(_ dto: CommerceStatisticsDTO) -> CommerceStatistics {
        CommerceStatistics(
            from: dto.from, to: dto.to, productShares: dto.productShares, carts: dto.carts,
            requestsByStatus: dto.requestsByStatus ?? [:], commerceOrders: dto.commerceOrders,
            cartToOrderRate: dto.cartToOrderRate)
    }
}
