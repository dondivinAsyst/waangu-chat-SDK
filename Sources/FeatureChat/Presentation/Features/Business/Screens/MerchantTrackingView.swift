//
//  MerchantTrackingView.swift
//  FeatureChat
//
//  The merchant's read of an order. The buyer's pickup code is never shown here.
//

import SwiftUI
import WaanguSharedUI

struct MerchantTrackingView: View {

    @StateObject private var viewModel: MerchantTrackingViewModel

    init(viewModel: MerchantTrackingViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            if let tracking = viewModel.tracking {
                VStack(alignment: .leading, spacing: 16) {
                    OrderTrackingSections(tracking: tracking, showsPickupCode: false)
                }
                .padding(.vertical, 8)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .detail) } }
        .navigationTitle(BusinessStrings.trackingTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .onBusinessOrderEvent(requestId: viewModel.requestId) { Task { await viewModel.load() } }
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
