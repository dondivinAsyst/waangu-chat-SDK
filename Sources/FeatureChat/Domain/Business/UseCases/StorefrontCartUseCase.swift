//
//  StorefrontCartUseCase.swift
//  FeatureChat
//
//  Turns what a buyer picked on the storefront or a product page into a cart. The contract only
//  creates a cart from a card shared in the conversation (`POST K/carts` takes a
//  `sharedMessageId`), and only the business shares cards. So: open or find the conversation with
//  the business, take the latest card it shared there, open its cart, and set the picked lines.
//  Without a shared card, nothing can be created: the caller opens the conversation instead.
//

import Foundation

enum StorefrontCartOutcome: Sendable {
    /// The cart of the latest shared card, with the picked lines set.
    case cart(conversationId: String, sharedMessageId: String, request: OrderRequest)
    /// The business has shared no card in the conversation yet: the picks could not be kept.
    case noSharedCard(conversationId: String)
}

protocol StorefrontCartUseCaseProtocol {
    func request(fromPicks lines: [CartLineInput], businessId: String) async throws -> StorefrontCartOutcome
}

struct StorefrontCartUseCase: StorefrontCartUseCaseProtocol {

    /// The conversation with a business, opened or found by Core (`POST /businesses/{id}/conversations`).
    private let conversationId: (String) async throws -> String
    /// The conversation's messages on this device.
    private let messages: (String) async throws -> [MessageDataItem]
    private let cart: any BusinessCartUseCasesProtocol

    init(conversationId: @escaping (String) async throws -> String,
         messages: @escaping (String) async throws -> [MessageDataItem],
         cart: any BusinessCartUseCasesProtocol) {
        self.conversationId = conversationId
        self.messages = messages
        self.cart = cart
    }

    func request(fromPicks lines: [CartLineInput], businessId: String) async throws -> StorefrontCartOutcome {
        let picked = lines.filter { $0.quantity > 0 }
        guard !picked.isEmpty else { throw BusinessError.invalidInput(field: "items") }
        let conversation = try await conversationId(businessId)
        // The latest product or storefront card: its `codeMessage` is the card id.
        let cards = (try? await messages(conversation)) ?? []
        guard let card = cards.filter({ $0.commerceShare != nil }).max(by: { $0.createdAt < $1.createdAt }) else {
            return .noSharedCard(conversationId: conversation)
        }
        // « Créer ou retrouver un panier »: the same card always gives the same draft.
        var request = try await cart.openCart(conversationId: conversation, sharedMessageId: card.codeMessage)
        // The full list: what is already in the draft, raised to what was just picked.
        var merged = Dictionary(uniqueKeysWithValues: request.lines.map { ($0.productRef, $0.quantity) })
        for line in picked { merged[line.productRef] = max(merged[line.productRef] ?? 0, line.quantity) }
        request = try await cart.setItems(
            conversationId: conversation, request: request,
            items: merged.map { CartLineInput(productRef: $0.key, quantity: $0.value) })
        return .cart(conversationId: conversation, sharedMessageId: card.codeMessage, request: request)
    }
}
