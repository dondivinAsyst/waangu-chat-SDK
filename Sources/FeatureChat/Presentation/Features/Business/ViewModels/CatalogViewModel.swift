//
//  CatalogViewModel.swift
//  FeatureChat
//
//  The catalog of one place: categories, products page by page, and the offers of what is on screen.
//

import Foundation

@MainActor
final class CatalogViewModel: ObservableObject {

    let business: BusinessSummary
    let location: BusinessLocation

    @Published private(set) var categories: [CatalogCategory] = []
    /// The category `code`; empty means all.
    @Published var category = ""
    @Published private(set) var products: [CatalogProduct] = []
    @Published private(set) var offers: [String: ProductOffer] = [:]
    @Published private(set) var provider: CommerceProvider?
    /// Why the catalog is not served, as the server wrote it.
    @Published private(set) var blockers: [String] = []
    @Published private(set) var isUnavailable = false
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published var errorMessage: String?

    /// Names of the Business categories by code. Ecommerce Lite gives no category name (backend, B11),
    /// so a catalog code is shown with the name of the Business category of the same code when there
    /// is one, and as the bare code otherwise.
    @Published private(set) var categoryNames: [String: String] = [:]

    private let useCases: any CatalogUseCasesProtocol
    private let loadCategoryNames: () async -> [String: String]
    /// `nil` once the last page was read.
    private var nextCursor: String?

    /// - Parameter provider: the one Core returned with a shared message; nil looks it up.
    init(business: BusinessSummary, location: BusinessLocation, useCases: any CatalogUseCasesProtocol,
         provider: CommerceProvider? = nil, categoryNames: @escaping () async -> [String: String] = { [:] }) {
        self.loadCategoryNames = categoryNames
        self.business = business
        self.location = location
        self.useCases = useCases
        self.provider = provider
    }

    /// What the category filter shows for a code.
    func categoryTitle(for code: String) -> String {
        categoryNames[code.uppercased()] ?? code
    }

    var isEmpty: Bool { hasLoaded && products.isEmpty && !isLoading && errorMessage == nil }

    /// Prices and stock are shown only when the provider implements them (`priceRead`, `stockRead`);
    /// a provider whose capabilities were not read hides nothing.
    var showsPrices: Bool { provider?.supports(CatalogUseCases.priceCapability) ?? true }
    var showsStock: Bool { provider?.supports(CatalogUseCases.stockCapability) ?? true }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            if provider == nil {
                switch try await useCases.catalogProvider() {
                case .unavailable(let reasons):
                    isUnavailable = true
                    blockers = reasons
                    return
                case .available(let found):
                    provider = found
                    isUnavailable = false
                    blockers = []
                }
            }
            // A provider known only by its code (from a shared message): read what it implements.
            if let current = provider, !current.capabilitiesKnown,
               let full = await useCases.provider(code: current.code) {
                provider = full
            }
            categoryNames = await loadCategoryNames()
            if let provider {
                categories = (try? await useCases.categories(
                    businessId: business.id, provider: provider, locationId: location.id)) ?? []
            }
            await reloadProducts()
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// A new category restarts at the first page, with the same place.
    func selectCategory(_ code: String) async {
        category = code
        await reloadProducts()
    }

    func loadMoreIfNeeded(current: CatalogProduct) async {
        guard current.id == products.last?.id, nextCursor != nil, !isLoading else { return }
        await loadPage(replacing: false)
    }

    func dismissError() { errorMessage = nil }

    private func reloadProducts() async {
        nextCursor = nil
        products = []
        offers = [:]
        await loadPage(replacing: true)
    }

    private func loadPage(replacing: Bool) async {
        guard let provider else { return }
        let wasLoading = isLoading
        isLoading = true
        defer { isLoading = wasLoading }
        do {
            // The cursor goes back exactly as received, with the same filters.
            let page = try await useCases.products(
                businessId: business.id, provider: provider, locationId: location.id,
                category: category, cursor: replacing ? nil : nextCursor)
            products = replacing ? page.items : products + page.items
            nextCursor = page.nextCursor
            hasLoaded = true
            errorMessage = nil
            await loadOffers(for: page.items, provider: provider)
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// Prices are indicative and a failed read only leaves them out: the catalog still shows.
    private func loadOffers(for items: [CatalogProduct], provider: CommerceProvider) async {
        guard !items.isEmpty, showsPrices || showsStock else { return }
        if let fresh = try? await useCases.offers(
            businessId: business.id, provider: provider, locationId: location.id,
            productRefs: items.map(\.productRef)) {
            offers.merge(fresh) { _, new in new }
        }
    }
}
