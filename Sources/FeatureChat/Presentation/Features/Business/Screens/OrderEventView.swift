//
//  OrderEventView.swift
//  FeatureChat
//
//  Opened by a commerce line in the thread: the buyer's order or the merchant's request.
//

import SwiftUI

struct OrderEventView<Buyer: View, Merchant: View>: View {

    @StateObject private var viewModel: OrderEventViewModel
    private let buyer: (OrderRequest) -> Buyer
    private let merchant: () -> Merchant

    init(viewModel: OrderEventViewModel,
         @ViewBuilder buyer: @escaping (OrderRequest) -> Buyer,
         @ViewBuilder merchant: @escaping () -> Merchant) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.buyer = buyer
        self.merchant = merchant
    }

    var body: some View {
        switch viewModel.state {
        case .loading:
            BusinessSkeletonPage(kind: .detail).task { await viewModel.load() }
        case .buyer(let request):
            buyer(request)
        case .merchant:
            merchant()
        case .failed(let message):
            VStack(spacing: 12) {
                Text(message).multilineTextAlignment(.center).foregroundStyle(.secondary)
                Button(BusinessStrings.retry) { Task { await viewModel.load() } }
            }
            .padding()
        }
    }
}
