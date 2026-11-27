//
//  OrderRequestViewModel.swift
//  FeatureChat
//
//  The buyer's cart and the request it becomes. Every write sends the full list with the current
//  version; on a version conflict the request is read again and the change is NOT re-applied: the
//  buyer sees the new state first (contract §7).
//

import Foundation

@MainActor
final class OrderRequestViewModel: ObservableObject {

    let conversationId: String
    let sharedMessageId: String
    let storefront: SharedStorefrontRef

    @Published private(set) var request: OrderRequest?
    @Published private(set) var isLoading = false
    @Published private(set) var isWorking = false
    /// `false` only when the provider is known not to implement `checkout`; unknown shows the action.
    @Published private(set) var canCheckout = true
    /// Said after a version conflict: the request changed, here is its new state.
    @Published private(set) var conflictNotice: String?
    @Published private(set) var submittedNotice: String?
    @Published var errorMessage: String?

    private let cart: any BusinessCartUseCasesProtocol
    /// Reads what the provider with this code implements; nil result = not known.
    private let providerLookup: (String) async -> CommerceProvider?
    /// A product to add once the cart is open (from a product card).
    private var pendingAdd: String?

    /// - Parameter initialRequest: a request already read (opened from a commerce event): the
    ///   cart is then not opened or created, only read again.
    init(conversationId: String, sharedMessageId: String, storefront: SharedStorefrontRef,
         addProductRef: String?, initialRequest: OrderRequest? = nil, cart: any BusinessCartUseCasesProtocol,
         providerLookup: @escaping (String) async -> CommerceProvider? = { _ in nil }) {
        self.request = initialRequest
        self.conversationId = conversationId
        self.sharedMessageId = sharedMessageId
        self.storefront = storefront
        self.pendingAdd = addProductRef
        self.cart = cart
        self.providerLookup = providerLookup
    }

    var canEdit: Bool { request?.isDraft == true }
    var canSubmit: Bool { canEdit && !(request?.lines.isEmpty ?? true) && !isWorking }

    /// Units across every line of the request.
    var itemCount: Int { request?.lines.reduce(0) { $0 + $1.quantity } ?? 0 }

    /// Where the request stands on the buyer's track (Demande · Réponse · Paiement · Retrait).
    /// Payment and pickup belong to the order Commerce creates, so a request never goes past Paiement.
    var journeyStep: Int {
        switch request?.status {
        case .submitted:  return 1
        case .confirmed:  return 2
        default:          return 0
        }
    }

    /// The business has to answer: the buyer is waiting.
    var isWaitingForBusiness: Bool { request?.status == .submitted }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            if let current = request {
                request = try await cart.reload(conversationId: conversationId, request: current)
            } else {
                request = try await cart.openCart(conversationId: conversationId, sharedMessageId: sharedMessageId)
            }
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return
        }
        await refreshCheckoutCapability()
        if let productRef = pendingAdd {
            pendingAdd = nil
            await add(productRef: productRef)
        }
    }

    /// Hides "Passer la commande" when the provider is known not to implement `checkout` (§7).
    private func refreshCheckoutCapability() async {
        let code = request?.storefront?.provider ?? storefront.provider
        guard !code.isEmpty, let provider = await providerLookup(code) else { return }
        canCheckout = provider.supports(CatalogUseCases.checkoutCapability)
    }

    // MARK: - Editing (draft only)

    /// Adds one unit, or one more of a product already in the cart.
    func add(productRef: String) async {
        let quantity = (request?.lines.first { $0.productRef == productRef }?.quantity ?? 0) + 1
        await change(productRef: productRef, quantity: quantity)
    }

    /// Sets a quantity; 0 removes the line (it is left out of the list).
    func change(productRef: String, quantity: Int) async {
        guard let current = request else { return }
        var items = current.lines
            .filter { $0.productRef != productRef }
            .map { CartLineInput(productRef: $0.productRef, quantity: $0.quantity) }
        if quantity > 0 { items.append(CartLineInput(productRef: productRef, quantity: quantity)) }
        await write { try await self.cart.setItems(conversationId: self.conversationId, request: current, items: items) }
    }

    func submit() async {
        guard let current = request, canSubmit else { return }
        await write {
            let sent = try await self.cart.submit(conversationId: self.conversationId, request: current)
            self.submittedNotice = BusinessStrings.requestSent
            return sent
        }
    }

    func dismissError() { errorMessage = nil }
    func dismissConflict() { conflictNotice = nil }
    func dismissSubmitted() { submittedNotice = nil }

    private func write(_ action: () async throws -> OrderRequest) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            request = try await action()
            errorMessage = nil
        } catch BusinessError.versionConflict {
            // Read the new version, show it, and leave the change to the buyer.
            await rereadAfterConflict()
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    private func rereadAfterConflict() async {
        guard let current = request else { return }
        do {
            request = try await cart.reload(conversationId: conversationId, request: current)
            conflictNotice = BusinessStrings.message(for: BusinessError.versionConflict)
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }
}
