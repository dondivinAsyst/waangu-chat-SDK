//
//  BusinessShareFlowView.swift
//  FeatureChat
//
//  The Business tab of the composer's attachment sheet: business → place → catalog, with a
//  "share" action on each product and one for the whole catalog.
//

import SwiftUI
import WaanguSharedUI

struct BusinessShareFlowView: View {

    let feature: ChatFeature
    let conversationId: String
    @StateObject private var viewModel: BusinessShareViewModel
    let onDone: () -> Void

    init(feature: ChatFeature, conversationId: String, viewModel: BusinessShareViewModel,
         onDone: @escaping () -> Void) {
        self.feature = feature
        self.conversationId = conversationId
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onDone = onDone
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.businesses) { business in
                    NavigationLink {
                        BusinessSharePlacesView(
                            feature: feature, conversationId: conversationId,
                            business: business, viewModel: viewModel)
                    } label: {
                        Text(business.displayName).font(.headline)
                    }
                }
            }
            .overlay {
                if viewModel.isLoading && viewModel.businesses.isEmpty {
                    BusinessSkeletonPage(kind: .list(), showsHeader: false)
                } else if viewModel.businesses.isEmpty {
                    ContentUnavailableView(BusinessStrings.noBusinessToShare, systemImage: "storefront")
                }
            }
            .navigationTitle(BusinessStrings.chooseBusiness)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.loadBusinesses() }
            .alert(BusinessStrings.errorTitle, isPresented: Binding(
                get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
            ) {
                Button(BusinessStrings.ok) { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .tint(ChatColors.primary)
    }
}

private struct BusinessSharePlacesView: View {

    let feature: ChatFeature
    let conversationId: String
    let business: BusinessSummary
    @ObservedObject var viewModel: BusinessShareViewModel

    var body: some View {
        List {
            ForEach(viewModel.locations) { location in
                NavigationLink {
                    ShareCatalogView(
                        catalog: feature.makeCatalogViewModel(business: business, location: location),
                        actions: feature.makeShareActionsViewModel(
                            conversationId: conversationId, business: business, location: location))
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(location.name).font(.headline)
                        if !location.addressLine.isEmpty {
                            Text(location.addressLine).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .list(rows: 3), showsHeader: false) } }
        .navigationTitle(business.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadLocations(of: business) }
    }
}

/// The catalog of one place, as the merchant shares from it.
private struct ShareCatalogView: View {

    @ObservedObject var catalog: CatalogViewModel
    @StateObject private var actions: BusinessShareActionsViewModel

    init(catalog: CatalogViewModel, actions: BusinessShareActionsViewModel) {
        self.catalog = catalog
        _actions = StateObject(wrappedValue: actions)
    }

    var body: some View {
        List {
            if catalog.isUnavailable {
                Section {
                    Text(BusinessStrings.catalogUnavailable).foregroundStyle(.secondary)
                    ForEach(catalog.blockers, id: \.self) { Text($0).font(.footnote) }
                }
            } else {
                Section {
                    TextField(BusinessStrings.shareCatalogText, text: $actions.catalogText, axis: .vertical)
                        .lineLimit(1...3)
                    Button(BusinessStrings.shareCatalog) {
                        if let provider = catalog.provider { Task { await actions.shareCatalog(provider: provider) } }
                    }
                    .disabled(catalog.provider == nil || actions.workingKey != nil)
                }
                Section {
                    ForEach(catalog.products) { product in
                        HStack {
                            Text(product.title).lineLimit(2)
                            Spacer()
                            Button(BusinessStrings.shareProduct) {
                                if let provider = catalog.provider {
                                    Task { await actions.shareProduct(product, provider: provider) }
                                }
                            }
                            .buttonStyle(.bordered)
                            .disabled(actions.workingKey != nil)
                        }
                        .task { await catalog.loadMoreIfNeeded(current: product) }
                    }
                }
            }
        }
        .overlay {
            if catalog.isLoading && catalog.products.isEmpty && !catalog.isUnavailable {
                BusinessSkeletonPage(kind: .list(), showsHeader: false)
            } else if catalog.isEmpty {
                ContentUnavailableView(BusinessStrings.catalogEmpty, systemImage: "shippingbox")
            }
        }
        .navigationTitle(BusinessStrings.shareTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await catalog.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { actions.errorMessage != nil }, set: { if !$0 { actions.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { actions.dismissError() }
        } message: {
            Text(actions.errorMessage ?? "")
        }
        .alert(actions.notice ?? "", isPresented: Binding(
            get: { actions.notice != nil }, set: { if !$0 { actions.dismissNotice() } })
        ) {
            Button(BusinessStrings.ok) { actions.dismissNotice() }
        }
    }
}
