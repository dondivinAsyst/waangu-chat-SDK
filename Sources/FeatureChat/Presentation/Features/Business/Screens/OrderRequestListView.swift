//
//  OrderRequestListView.swift
//  FeatureChat
//
//  The requests of one conversation (design v5 · S9 « Commandes »): each with its lines and its
//  status pill; a row opens the same screen a commerce line in the thread opens. One conversation
//  can hold several orders, each with its own tracking.
//

import SwiftUI
import WaanguSharedUI

struct OrderRequestListView: View {

    @StateObject private var viewModel: OrderRequestListViewModel
    let onOpen: (OrderRequest) -> Void

    init(viewModel: OrderRequestListViewModel, onOpen: @escaping (OrderRequest) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpen = onOpen
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(
                    eyebrow: viewModel.scope.isMine ? BusinessStrings.myRequestsTitle : BusinessStrings.receivedRequestsTitle,
                    title: BusinessStrings.ordersTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)
                BusinessSectionTitle(title: BusinessStrings.ordersCount(viewModel.requests.count)).businessRise(1)
                BusinessRowsCard {
                    if let message = viewModel.errorMessage {
                        BusinessEmptyText(text: message)
                    } else if viewModel.requests.isEmpty && !viewModel.isLoading {
                        BusinessEmptyText(text: BusinessStrings.noRequests)
                    }
                    ForEach(Array(viewModel.requests.enumerated()), id: \.element.id) { index, request in
                        if index > 0 { BusinessDivider() }
                        Button { onOpen(request) } label: { row(request) }
                            .buttonStyle(ScaleButtonStyle())
                    }
                    if viewModel.canLoadMore {
                        BusinessSkeletonRow()
                            .onAppear { Task { await viewModel.loadMore() } }
                    }
                }
                .animation(.businessEase(0.4), value: viewModel.requests.map(\.id))
                .businessRise(1)
                BusinessNote(text: BusinessStrings.ordersNote).businessRise(2)
            }
            .padding(.bottom, 40)
        }
        .businessPage()
        .overlay { if viewModel.isLoading && viewModel.requests.isEmpty { BusinessSkeletonPage(kind: .list()) } }
        .businessNavigationBar()
        .task { await viewModel.reload() }
        .refreshable { await viewModel.reload() }
        .tint(ChatColors.primary)
    }

    /// The lines as the title (600), how many as the grey line, the status pill on the right.
    private func row(_ request: OrderRequest) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(request.lines.map { $0.title.isEmpty ? $0.productRef : $0.title }.joined(separator: ", "))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                    .lineLimit(1)
                Text(BusinessStrings.requestSummary(lines: request.lines.count))
                    .font(.system(size: 13))
                    .foregroundStyle(ChatColors.secondaryText)
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Circle().fill(tint(request.status)).frame(width: 8, height: 8)
                Text(BusinessStrings.status(request.status)).lineLimit(1)
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(tint(request.status))
            .padding(.trailing, 6)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private func tint(_ status: OrderRequestStatus) -> Color {
        switch status {
        case .submitted: return AppColors.statusWarning
        case .cancelled, .draft, .other: return ChatColors.secondaryText
        case .confirmed: return ChatColors.primary
        }
    }
}
