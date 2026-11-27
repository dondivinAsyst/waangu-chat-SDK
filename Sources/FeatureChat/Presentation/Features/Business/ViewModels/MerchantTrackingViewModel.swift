//
//  MerchantTrackingViewModel.swift
//  FeatureChat
//
//  The merchant's read of an order. It never carries the buyer's pickup code.
//

import Foundation

@MainActor
final class MerchantTrackingViewModel: ObservableObject {

    let conversationId: String
    let requestId: String

    @Published private(set) var tracking: OrderTracking?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let checkout: any BusinessCheckoutUseCasesProtocol

    init(conversationId: String, requestId: String, checkout: any BusinessCheckoutUseCasesProtocol) {
        self.conversationId = conversationId
        self.requestId = requestId
        self.checkout = checkout
    }

    func load() async {
        isLoading = tracking == nil
        defer { isLoading = false }
        do {
            tracking = try await checkout.merchantTracking(conversationId: conversationId, requestId: requestId)
            errorMessage = nil
        } catch {
            if tracking == nil { errorMessage = BusinessStrings.message(for: error) }
        }
    }

    func dismissError() { errorMessage = nil }
}
