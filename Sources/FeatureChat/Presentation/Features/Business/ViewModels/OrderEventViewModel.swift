//
//  OrderEventViewModel.swift
//  FeatureChat
//
//  Which screen a commerce line in the thread opens. The line names a request; whether this account
//  is its buyer or the merchant is found by asking Core: the buyer's read answers for the buyer,
//  and is refused or unavailable for anyone else.
//

import Foundation

@MainActor
final class OrderEventViewModel: ObservableObject {

    enum State: Equatable {
        case loading
        case buyer(OrderRequest)
        case merchant
        case failed(String)
    }

    let conversationId: String
    let requestId: String

    @Published private(set) var state: State = .loading

    private let cart: any BusinessCartUseCasesProtocol

    init(conversationId: String, requestId: String, cart: any BusinessCartUseCasesProtocol) {
        self.conversationId = conversationId
        self.requestId = requestId
        self.cart = cart
    }

    func load() async {
        state = .loading
        do {
            state = .buyer(try await cart.order(conversationId: conversationId, requestId: requestId))
        } catch let error as BusinessError {
            switch error {
            // Not the buyer of this request: the merchant's view answers for it.
            case .unavailable, .forbidden: state = .merchant
            default: state = .failed(BusinessStrings.message(for: error))
            }
        } catch {
            state = .failed(BusinessStrings.message(for: error))
        }
    }
}
