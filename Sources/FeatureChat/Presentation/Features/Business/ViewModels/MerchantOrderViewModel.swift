//
//  MerchantOrderViewModel.swift
//  FeatureChat
//
//  A request received in a conversation, and the merchant's decision on it.
//

import Foundation

@MainActor
final class MerchantOrderViewModel: ObservableObject {

    let conversationId: String
    let requestId: String

    @Published private(set) var request: OrderRequest?
    @Published private(set) var canDecide = false
    @Published private(set) var isLoading = false
    @Published private(set) var isWorking = false
    @Published private(set) var conflictNotice: String?
    @Published var errorMessage: String?

    /// The merchant's read of the order once the request is confirmed (no pickup code, §8.9).
    @Published private(set) var tracking: OrderTracking?

    private let cart: any BusinessCartUseCasesProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol
    private let checkout: (any BusinessCheckoutUseCasesProtocol)?

    init(conversationId: String, requestId: String, cart: any BusinessCartUseCasesProtocol,
         spaces: any BusinessSpacesUseCasesProtocol, checkout: (any BusinessCheckoutUseCasesProtocol)? = nil) {
        self.conversationId = conversationId
        self.requestId = requestId
        self.cart = cart
        self.spaces = spaces
        self.checkout = checkout
    }

    /// Only a submitted request can be decided, by a member whose role allows it
    /// (`OWNER`, `ADMIN`, `STAFF`, §2). The server still checks the conversation and the place.
    var showsDecision: Bool { request?.status == .submitted && canDecide }

    /// The `paymentStatus` values Core treats as settled (backend answer A7).
    private static let settledPaymentStatuses: Set<String> = ["CAPTURED", "PAID", "REFUNDED"]

    var isPaid: Bool {
        Self.settledPaymentStatuses.contains(tracking?.paymentStatus?.uppercased() ?? "")
    }

    var isRefused: Bool { request?.status == .cancelled }

    /// Where the order stands on the merchant's track (Reçue · Confirmée · Payée · Retirée), read
    /// from the request and its tracking: no endpoint moves these steps from here.
    var journeyStep: Int {
        if tracking?.pickedUpAt != nil { return 4 }
        if isPaid { return 2 }
        if request?.status == .confirmed { return 1 }
        return 0
    }

    /// Paid: the buyer comes to the counter with the code.
    var isWaitingForBuyer: Bool { journeyStep == 1 || journeyStep == 2 }

    /// The status pill: « À traiter », « Confirmée », « Payée », « Retirée » or « Refusée ».
    var statusBadge: String {
        if isRefused { return BusinessStrings.statusRefused }
        switch journeyStep {
        case 0:  return BusinessStrings.toDo
        case 1:  return BusinessStrings.statusConfirmedShort
        case 2:  return BusinessStrings.statusPaid
        default: return BusinessStrings.pickedUp
        }
    }

    /// What the step asks of the merchant.
    var statusHint: String {
        if isRefused { return BusinessStrings.hintRefused }
        switch journeyStep {
        case 0:  return BusinessStrings.hintDecide
        case 1:  return BusinessStrings.hintAwaitPayment
        case 2:  return BusinessStrings.hintPrepare
        default: return BusinessStrings.hintDone
        }
    }

    /// The conversation's received requests (S9), for the place this request was made at.
    var ordersScope: OrderRequestScope? {
        guard let storefront = request?.storefront else { return nil }
        return .received(BusinessSummary(id: storefront.businessId, displayName: ""), locationId: storefront.locationId)
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await cart.merchantOrder(conversationId: conversationId, requestId: requestId)
            request = loaded
            canDecide = await role(for: loaded)
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
        await loadTracking()
    }

    /// Tracking exists only for a confirmed request; before that there is nothing to read. A failed
    /// read keeps what is on screen.
    private func loadTracking() async {
        guard request?.status == .confirmed, let checkout else { return }
        if let read = try? await checkout.merchantTracking(conversationId: conversationId, requestId: requestId) {
            tracking = read
        }
    }

    func decide(_ decision: MerchantDecision) async {
        guard let current = request, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            request = try await cart.decide(conversationId: conversationId, request: current, decision: decision)
            errorMessage = nil
            await loadTracking()
        } catch BusinessError.versionConflict {
            // The request changed: show its new state, decide again from there.
            do {
                request = try await cart.merchantOrder(conversationId: conversationId, requestId: requestId)
                conflictNotice = BusinessStrings.message(for: BusinessError.versionConflict)
            } catch {
                errorMessage = BusinessStrings.message(for: error)
            }
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
    func dismissConflict() { conflictNotice = nil }

    /// Whether the member's role in the request's business may decide. Unknown means no.
    private func role(for request: OrderRequest) async -> Bool {
        guard let businessId = request.storefront?.businessId else { return false }
        var offset: Int? = 0
        while let next = offset {
            guard let page = try? await spaces.myBusinesses(limit: 25, offset: next) else { return false }
            if let business = page.items.first(where: { $0.id == businessId }) {
                return business.role?.allows(.decideOrderRequests) ?? false
            }
            offset = page.nextOffset
        }
        return false
    }
}
