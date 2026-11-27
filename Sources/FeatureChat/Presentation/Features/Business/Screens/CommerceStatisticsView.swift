//
//  CommerceStatisticsView.swift
//  FeatureChat
//
//  Shares, carts, requests by state, orders and the cart-to-order rate of a place over a period.
//

import SwiftUI
import WaanguSharedUI

struct CommerceStatisticsView: View {

    @StateObject private var viewModel: CommerceStatisticsViewModel

    init(viewModel: CommerceStatisticsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            Section {
                Picker(BusinessStrings.statisticsTitle, selection: $viewModel.range) {
                    ForEach(StatisticsRange.allCases, id: \.self) { Text(BusinessStrings.range($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                if viewModel.locations.count > 1 {
                    Picker(BusinessStrings.fieldLocation, selection: $viewModel.selectedLocationId) {
                        ForEach(viewModel.locations) { Text($0.name).tag($0.id) }
                    }
                }
            }

            if let stats = viewModel.statistics {
                Section {
                    row(BusinessStrings.statsShares, stats.productShares)
                    row(BusinessStrings.statsCarts, stats.carts)
                    row(BusinessStrings.statsOrders, stats.commerceOrders)
                    // An absent rate means no ratio can be computed: never shown as 0 %.
                    LabeledContent(
                        BusinessStrings.statsRate,
                        value: stats.cartToOrderPercent.map { Self.percent($0) } ?? BusinessStrings.statsRateUnavailable)
                }
                if !viewModel.requestCounts.isEmpty {
                    Section(BusinessStrings.statsRequests) {
                        ForEach(viewModel.requestCounts, id: \.status) { item in
                            LabeledContent(BusinessStrings.status(OrderRequestStatus(rawValue: item.status)),
                                           value: "\(item.count)")
                        }
                    }
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.statistics == nil { BusinessSkeletonPage(kind: .list(rows: 4), showsHeader: false) }
        }
        .navigationTitle(BusinessStrings.statisticsTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.reload() }
        .onChange(of: viewModel.range) { _, _ in Task { await viewModel.reload() } }
        .onChange(of: viewModel.selectedLocationId) { _, _ in Task { await viewModel.reload() } }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    @ViewBuilder
    private func row(_ title: String, _ value: Int?) -> some View {
        LabeledContent(title, value: value.map(String.init) ?? "—")
    }

    private static func percent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1))) + " %"
    }
}
