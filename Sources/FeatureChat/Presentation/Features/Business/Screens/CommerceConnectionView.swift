//
//  CommerceConnectionView.swift
//  FeatureChat
//
//  Read-only: whether the business is connected to a Commerce provider. The setup is done by operations.
//

import SwiftUI
import WaanguSharedUI

struct CommerceConnectionView: View {

    @StateObject private var viewModel: CommerceConnectionViewModel

    init(viewModel: CommerceConnectionViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            if let message = viewModel.errorMessage {
                Section { Text(message).foregroundStyle(.secondary) }
            }
            ForEach(viewModel.statuses) { item in
                Section(item.provider.displayName ?? item.provider.code) {
                    LabeledContent(BusinessStrings.connectionStatusLabel,
                                   value: BusinessStrings.connectionStatus(item.connection?.status))
                    if let connection = item.connection, connection.needsReverification() {
                        Label(BusinessStrings.connectionToRecheck, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if viewModel.statuses.isEmpty && !viewModel.isLoading && viewModel.errorMessage == nil {
                Text(BusinessStrings.connectionNone).foregroundStyle(.secondary)
            }
            Section { Text(BusinessStrings.connectionFooter).font(.footnote).foregroundStyle(.secondary) }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .list(rows: 4), showsHeader: false) } }
        .navigationTitle(BusinessStrings.connectionTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .tint(ChatColors.primary)
    }
}
