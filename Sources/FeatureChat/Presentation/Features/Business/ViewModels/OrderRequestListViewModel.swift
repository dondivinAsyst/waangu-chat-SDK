//
//  OrderRequestListViewModel.swift
//  FeatureChat
//
//  The requests of one conversation, paged by offset: the buyer's own or those a place received.
//

import Foundation

@MainActor
final class OrderRequestListViewModel: ObservableObject {

    let conversationId: String
    let scope: OrderRequestScope

    @Published private(set) var requests: [OrderRequest] = []
    @Published private(set) var isLoading = false
    @Published private(set) var canLoadMore = false
    @Published var errorMessage: String?

    private let useCases: any OrderRequestListUseCasesProtocol
    private var nextOffset: Int?

    init(conversationId: String, scope: OrderRequestScope, useCases: any OrderRequestListUseCasesProtocol) {
        self.conversationId = conversationId
        self.scope = scope
        self.useCases = useCases
    }

    func reload() async {
        nextOffset = nil
        await fetch(offset: 0, replacing: true)
    }

    func loadMore() async {
        guard let offset = nextOffset, !isLoading else { return }
        await fetch(offset: offset, replacing: false)
    }

    private func fetch(offset: Int, replacing: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page: OrderRequestPage
            switch scope {
            case .mine:
                page = try await useCases.mine(conversationId: conversationId, offset: offset)
            case .received(let business, let locationId):
                page = try await useCases.received(
                    conversationId: conversationId, businessId: business.id, locationId: locationId, offset: offset)
            }
            requests = replacing ? page.items : requests + page.items.filter { new in !requests.contains { $0.id == new.id } }
            nextOffset = page.nextOffset
            canLoadMore = page.nextOffset != nil
            errorMessage = nil
        } catch {
            if requests.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }
}
