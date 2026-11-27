//
//  CatalogView.swift
//  FeatureChat
//
//  The catalog of one place: products, categories, indicative prices and availability.
//

import SwiftUI
import WaanguSharedUI

struct CatalogView: View {

    @StateObject private var viewModel: CatalogViewModel
    private let onOpenProduct: (CatalogProduct, String) -> Void

    init(viewModel: CatalogViewModel, onOpenProduct: @escaping (CatalogProduct, String) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpenProduct = onOpenProduct
    }

    var body: some View {
        List {
            if viewModel.isUnavailable {
                Section {
                    Text(BusinessStrings.catalogUnavailable).foregroundStyle(.secondary)
                    ForEach(viewModel.blockers, id: \.self) { Text($0).font(.footnote) }
                }
            } else {
                if !viewModel.categories.isEmpty {
                    Section {
                        Picker(BusinessStrings.fieldCategory, selection: Binding(
                            get: { viewModel.category },
                            set: { code in Task { await viewModel.selectCategory(code) } })
                        ) {
                            Text(BusinessStrings.allCategories).tag("")
                            ForEach(viewModel.categories) { Text("\(viewModel.categoryTitle(for: $0.code)) (\($0.productCount))").tag($0.code) }
                        }
                    }
                }
                Section {
                    ForEach(viewModel.products) { product in
                        Button {
                            if let code = viewModel.provider?.code { onOpenProduct(product, code) }
                        } label: {
                            ProductRow(product: product, offer: viewModel.offers[product.productRef],
                                       showsPrice: viewModel.showsPrices, showsStock: viewModel.showsStock)
                        }
                        .buttonStyle(.plain)
                        .task { await viewModel.loadMoreIfNeeded(current: product) }
                    }
                } footer: {
                    if viewModel.showsPrices { Text(BusinessStrings.indicativeFooter) }
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.products.isEmpty && !viewModel.isUnavailable {
                BusinessSkeletonPage(kind: .list(), showsHeader: false)
            } else if viewModel.isEmpty {
                ContentUnavailableView(BusinessStrings.catalogEmpty, systemImage: "shippingbox")
            }
        }
        .navigationTitle(BusinessStrings.catalogTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }
}

/// Price, promotion and availability of one product, in the way both the row and the sheet show them.
struct OfferSummary: View {
    let offer: ProductOffer?
    /// Hidden when the provider does not implement `priceRead` / `stockRead` (contract §7).
    var showsPrice = true
    var showsStock = true

    var body: some View {
        // Re-evaluated every few seconds: an availability turns unknown 60 s after it was observed,
        // while the screen stays open.
        TimelineView(.periodic(from: .now, by: 10)) { context in
            content(now: context.date)
        }
    }

    private func content(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if !showsPrice {
                EmptyView()
            } else if let price = offer?.displayedPrice {
                HStack(spacing: 6) {
                    Text(PriceText.string(price)).font(.subheadline.weight(.semibold))
                    if let struck = offer?.struckPrice {
                        Text(PriceText.string(struck)).font(.footnote).strikethrough().foregroundStyle(.secondary)
                    }
                }
                if let name = offer?.promotionName, !name.isEmpty {
                    Text(name).font(.caption).foregroundStyle(ChatColors.primary)
                }
            } else {
                Text(BusinessStrings.priceNotProvided).font(.footnote).foregroundStyle(.secondary)
            }
            if showsStock {
                Text(stockText(at: now)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    /// Absent or old stock is "unknown", never "in stock".
    private func stockText(at now: Date) -> String {
        switch offer?.stock(at: now) ?? .unknown {
        case .inStock(let quantity):
            return quantity.map(BusinessStrings.stockQuantity) ?? BusinessStrings.stockInStock
        case .outOfStock: return BusinessStrings.stockOut
        case .unknown:    return BusinessStrings.stockUnknown
        }
    }
}

private struct ProductRow: View {
    let product: CatalogProduct
    let offer: ProductOffer?
    let showsPrice: Bool
    let showsStock: Bool

    var body: some View {
        HStack(spacing: 12) {
            image
            VStack(alignment: .leading, spacing: 4) {
                Text(product.title).font(.headline).lineLimit(2)
                OfferSummary(offer: offer, showsPrice: showsPrice, showsStock: showsStock)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }

    private var image: some View {
        let placeholder = Image(systemName: "shippingbox")
            .foregroundStyle(ChatColors.primary)
            .frame(width: 56, height: 56)
            .background(ChatColors.primary.opacity(0.12))
        return Group {
            if let url = product.imageURL.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
