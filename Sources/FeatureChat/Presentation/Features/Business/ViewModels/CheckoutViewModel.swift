//
//  CheckoutViewModel.swift
//  FeatureChat
//
//  The buyer's order: place it, choose how to pay, follow it. States stay apart: the Chat request
//  (given), the order, the payment and the delivery (Commerce's, shown as received).
//

import Foundation

@MainActor
final class CheckoutViewModel: ObservableObject {

    let conversationId: String
    let request: OrderRequest

    /// What the buyer types: the most they accept, and its currency. Never computed.
    @Published var currency = ""
    @Published var maxTotal = ""

    @Published private(set) var checkout: OrderCheckout?
    @Published private(set) var intent: PaymentIntent?
    @Published private(set) var tracking: OrderTracking?
    @Published private(set) var isLoading = false
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    private let useCases: any BusinessCheckoutUseCasesProtocol
    /// The body of an attempt that may have reached Commerce. A retry sends it again unchanged
    /// (§5), even if the fields were edited; it is dropped once the order exists or was refused.
    private var lockedBody: (currency: String, maxTotal: String)?

    init(conversationId: String, request: OrderRequest, checkout: any BusinessCheckoutUseCasesProtocol) {
        self.conversationId = conversationId
        self.request = request
        self.useCases = checkout
    }

    var hasOrder: Bool { checkout != nil }
    var canPlaceOrder: Bool { !hasOrder && !isWorking && request.status == .confirmed }

    /// The `paymentStatus` values Core treats as settled (backend answer A7). `AUTHORIZED` is not
    /// one: the money is only held, so the buyer may still change the method.
    private static let settledPaymentStatuses: Set<String> = ["CAPTURED", "PAID", "REFUNDED"]

    /// Commerce says the payment is settled.
    var isPaymentSettled: Bool {
        Self.settledPaymentStatuses.contains(tracking?.paymentStatus?.uppercased() ?? "")
    }

    var isPickedUp: Bool { tracking?.pickedUpAt != nil }

    /// The payment can still be chosen: the order exists, nothing is settled or picked up yet.
    var canChoosePayment: Bool { hasOrder && !isPaymentSettled && !isPickedUp }

    /// Where the order stands on the buyer's track (Demande · Réponse · Paiement · Retrait). A
    /// checkout always follows a confirmed request, so the first two steps are done.
    var journeyStep: Int {
        if isPickedUp { return 4 }
        let paymentChosen = intent != nil || tracking?.payment != nil
        if isPaymentSettled || paymentChosen || tracking?.readyForPickupAt != nil { return 3 }
        return 2
    }

    /// Paid or paying, the order waits for the business to have it ready.
    var isWaitingForBusiness: Bool { journeyStep == 3 && tracking?.readyForPickupAt == nil }

    /// An order may already exist (a previous attempt whose answer was lost): look first.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            if checkout == nil {
                checkout = try await useCases.existingCheckout(conversationId: conversationId, requestId: request.id)
            }
            if checkout != nil { await refreshTracking() }
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func placeOrder() async {
        guard canPlaceOrder else { return }
        isWorking = true
        defer { isWorking = false }
        let body = lockedBody ?? (currency, maxTotal)
        do {
            checkout = try await useCases.checkout(
                conversationId: conversationId, request: request, currency: body.currency, maxTotal: body.maxTotal)
            lockedBody = nil
            errorMessage = nil
            await refreshTracking()
        } catch let error as BusinessError {
            switch error {
            // Sent as typed and answered: a refusal is final, the next try is a new body.
            case .invalidInput, .refused, .forbidden, .unavailable, .versionConflict: lockedBody = nil
            // May have reached Commerce: the next try repeats this exact body.
            default: lockedBody = body
            }
            errorMessage = BusinessStrings.message(for: error)
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// « Créer la commande » with the method already picked: the order first, then the payment
    /// intent (the server needs the order before a method can be chosen).
    func placeOrder(paying method: PaymentMethod) async {
        if !hasOrder { await placeOrder() }
        guard hasOrder else { return }
        await pay(method)
    }

    /// The method of the payment intent, once one was chosen.
    var chosenMethod: PaymentMethod? {
        (intent?.method ?? tracking?.payment?.method).flatMap { PaymentMethod(rawValue: $0.uppercased()) }
    }

    func pay(_ method: PaymentMethod) async {
        guard hasOrder, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            intent = try await useCases.choosePayment(conversationId: conversationId, requestId: request.id, method: method)
            errorMessage = nil
            await refreshTracking()
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func refreshTracking() async {
        do {
            tracking = try await useCases.tracking(conversationId: conversationId, requestId: request.id)
        } catch {
            // The order stays on screen: a failed refresh only says so.
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
