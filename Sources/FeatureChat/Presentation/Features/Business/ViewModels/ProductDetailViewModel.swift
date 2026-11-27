//
//  ProductDetailViewModel.swift
//  FeatureChat
//
//  One product: its sheet and its offer.
//

import Foundation

@MainActor
final class ProductDetailViewModel: ObservableObject {

    let business: BusinessSummary
    let location: BusinessLocation

    /// What the catalog row already showed; replaced by the fresh read of the sheet.
    @Published private(set) var product: CatalogProduct
    @Published private(set) var offer: ProductOffer?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private var provider: CommerceProvider
    private let useCases: any CatalogUseCasesProtocol

    init(business: BusinessSummary, location: BusinessLocation, product: CatalogProduct,
         provider: CommerceProvider, useCases: any CatalogUseCasesProtocol) {
        self.business = business
        self.location = location
        self.product = product
        self.provider = provider
        self.useCases = useCases
    }

    var showsPrices: Bool { provider.supports(CatalogUseCases.priceCapability) }
    var showsStock: Bool { provider.supports(CatalogUseCases.stockCapability) }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        if !provider.capabilitiesKnown, let full = await useCases.provider(code: provider.code) {
            provider = full
        }
        do {
            product = try await useCases.product(
                businessId: business.id, provider: provider, locationId: location.id,
                productRef: product.productRef)
            errorMessage = nil
        } catch {
            // The row's own copy stays on screen.
            errorMessage = BusinessStrings.message(for: error)
        }
        // The offer is indicative: its absence leaves the price "not provided", not an error.
        guard showsPrices || showsStock else { return }
        offer = try? await useCases.offers(
            businessId: business.id, provider: provider, locationId: location.id,
            productRefs: [product.productRef])[product.productRef]
    }

    func dismissError() { errorMessage = nil }
}
