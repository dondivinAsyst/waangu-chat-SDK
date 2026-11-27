//
//  SharedCardView.swift
//  FeatureChat
//
//  The card of a shared message. Core validates it before anything else is shown; if it is
//  withdrawn or refused, the screen says so and offers no action (the message text stays in the
//  conversation). "Ajouter au panier" opens the cart of this message.
//

import SwiftUI
import WaanguSharedUI

struct SharedCardView: View {

    @StateObject private var viewModel: SharedCardViewModel
    private let onAddToCart: (SharedStorefrontRef, String?) -> Void
    private let onOpenCatalog: (BusinessSummary, BusinessLocation, String) -> Void
    private let onOpenProduct: (BusinessSummary, BusinessLocation, CatalogProduct, String) -> Void

    init(
        viewModel: SharedCardViewModel,
        onAddToCart: @escaping (SharedStorefrontRef, String?) -> Void,
        onOpenCatalog: @escaping (BusinessSummary, BusinessLocation, String) -> Void,
        onOpenProduct: @escaping (BusinessSummary, BusinessLocation, CatalogProduct, String) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onAddToCart = onAddToCart
        self.onOpenCatalog = onOpenCatalog
        self.onOpenProduct = onOpenProduct
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                BusinessSkeletonPage(kind: .grid(items: 4))
            case .unavailable:
                ContentUnavailableView(BusinessStrings.cardUnavailable, systemImage: "nosign")
            case .retryLater:
                VStack(spacing: 12) {
                    Text(BusinessStrings.cardRetryLater).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button(BusinessStrings.retry) { Task { await viewModel.load() } }
                }
                .padding()
            case .failed(let message):
                VStack(spacing: 12) {
                    Text(message).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button(BusinessStrings.retry) { Task { await viewModel.load() } }
                }
                .padding()
            case .ready(let card):
                content(card)
            }
        }
        .navigationTitle(BusinessStrings.cardTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .tint(ChatColors.primary)
    }

    /// The card carries ids, not names: the screens it opens only need those.
    private func content(_ card: SharedCard) -> some View {
        let business = BusinessSummary(id: card.storefront.businessId, displayName: "")
        let location = BusinessLocation(id: card.storefront.locationId, name: "")
        let provider = card.storefront.provider
        return List {
            if let product = card.product {
                Section {
                    Text(product.title).font(.title3.weight(.semibold))
                    if let description = product.description, !description.isEmpty {
                        Text(description).foregroundStyle(.secondary)
                    }
                    Button(BusinessStrings.cardOpenProduct) { onOpenProduct(business, location, product, provider) }
                }
            }
            Section {
                // A cart always starts from a shared message (contract §4): this one.
                Button(BusinessStrings.addToCart) { onAddToCart(card.storefront, card.product?.productRef) }
                Button(BusinessStrings.cardOpenCatalog) { onOpenCatalog(business, location, provider) }
            }
        }
    }
}
