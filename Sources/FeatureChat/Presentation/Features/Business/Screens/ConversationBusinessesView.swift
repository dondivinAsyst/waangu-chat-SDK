//
//  ConversationBusinessesView.swift
//  FeatureChat
//
//  What a conversation holds from the business side: each business's storefront, the buyer's own
//  requests and, for a member who handles them, the requests received per place.
//

import SwiftUI
import WaanguSharedUI

struct ConversationBusinessesView: View {

    @StateObject private var viewModel: ConversationBusinessesViewModel
    let onNavigate: (BusinessRoute) -> Void

    init(viewModel: ConversationBusinessesViewModel, onNavigate: @escaping (BusinessRoute) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onNavigate = onNavigate
    }

    var body: some View {
        List {
            if let message = viewModel.errorMessage {
                Section { Text(message).foregroundStyle(.secondary) }
            }
            Section {
                ForEach(viewModel.businesses) { item in
                    Button { onNavigate(.storefront(item.summary)) } label: {
                        Label(item.summary.displayName, systemImage: "storefront")
                    }
                }
                Button {
                    onNavigate(.requests(conversationId: viewModel.conversationId, scope: .mine))
                } label: { Label(BusinessStrings.myRequestsTitle, systemImage: "bag") }
            }
            ForEach(viewModel.businesses.filter { !$0.handledLocations.isEmpty }) { item in
                Section(item.summary.displayName) {
                    ForEach(item.handledLocations) { place in
                        Button {
                            onNavigate(.requests(conversationId: viewModel.conversationId,
                                                 scope: .received(item.summary, locationId: place.id)))
                        } label: {
                            Label("\(BusinessStrings.receivedRequestsTitle) · \(place.name)", systemImage: "tray")
                        }
                    }
                }
            }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .list(rows: 3), showsHeader: false) } }
        .navigationTitle(BusinessStrings.conversationBusinessTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .tint(ChatColors.primary)
    }
}
