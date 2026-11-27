//
//  CatalogUseCases.swift
//  FeatureChat
//
//  The buyer catalog of one place: which provider serves it, its products, categories and offers.
//

import Foundation

protocol CatalogUseCasesProtocol: Sendable {
    /// The provider that serves the catalog (`catalogRead`), or the server's reasons why none does.
    func catalogProvider() async throws -> ProviderChoice

    /// The provider with this code, capabilities read. Nil when the list cannot be read or has no
    /// such provider: the caller then keeps what it has.
    func provider(code: String) async -> CommerceProvider?

    func products(businessId: String, provider: CommerceProvider, locationId: String,
                  category: String?, cursor: String?) async throws -> BusinessCursorPage<CatalogProduct>
    func categories(businessId: String, provider: CommerceProvider, locationId: String) async throws -> [CatalogCategory]
    func product(businessId: String, provider: CommerceProvider, locationId: String, productRef: String) async throws -> CatalogProduct

    /// Prices and availability for `productRefs`, keyed by product. At most 50 distinct products
    /// per call (§3): a longer list is read in several calls.
    func offers(businessId: String, provider: CommerceProvider, locationId: String,
                productRefs: [String]) async throws -> [String: ProductOffer]
}

final class CatalogUseCases: CatalogUseCasesProtocol {

    static let catalogCapability = "catalogRead"
    /// Capabilities named by the contract (§7): what a screen hides when the provider lacks it.
    static let priceCapability = "priceRead"
    static let stockCapability = "stockRead"
    static let checkoutCapability = "checkout"
    static let pageSize = 25
    static let maxOffersPerCall = 50

    private let repository: any CommerceRepositoryProtocol

    init(repository: any CommerceRepositoryProtocol) {
        self.repository = repository
    }

    func catalogProvider() async throws -> ProviderChoice {
        let providers = try await repository.providers()
        if let provider = providers.first(where: { $0.supports(Self.catalogCapability) }) {
            return .available(provider)
        }
        return .unavailable(blockers: providers.flatMap(\.blockers))
    }

    func provider(code: String) async -> CommerceProvider? {
        (try? await repository.providers())?.first { $0.code.caseInsensitiveCompare(code) == .orderedSame }
    }

    func products(businessId: String, provider: CommerceProvider, locationId: String,
                  category: String?, cursor: String?) async throws -> BusinessCursorPage<CatalogProduct> {
        let code = category?.trimmingCharacters(in: .whitespaces)
        return try await repository.products(
            businessId: businessId, provider: provider.code, locationId: locationId, limit: Self.pageSize,
            cursor: cursor, category: (code?.isEmpty ?? true) ? nil : code)
    }

    func categories(businessId: String, provider: CommerceProvider, locationId: String) async throws -> [CatalogCategory] {
        try await repository.categories(businessId: businessId, provider: provider.code, locationId: locationId)
    }

    func product(businessId: String, provider: CommerceProvider, locationId: String, productRef: String) async throws -> CatalogProduct {
        try await repository.product(
            businessId: businessId, provider: provider.code, locationId: locationId, productRef: productRef)
    }

    func offers(businessId: String, provider: CommerceProvider, locationId: String,
                productRefs: [String]) async throws -> [String: ProductOffer] {
        // Distinct, in order: the server refuses a repeated product.
        var seen = Set<String>()
        let distinct = productRefs.filter { seen.insert($0).inserted }
        var result: [String: ProductOffer] = [:]
        var start = 0
        while start < distinct.count {
            let chunk = Array(distinct[start..<min(start + Self.maxOffersPerCall, distinct.count)])
            for offer in try await repository.offers(
                businessId: businessId, provider: provider.code, locationId: locationId, productRefs: chunk) {
                result[offer.productRef] = offer
            }
            start += Self.maxOffersPerCall
        }
        return result
    }
}
