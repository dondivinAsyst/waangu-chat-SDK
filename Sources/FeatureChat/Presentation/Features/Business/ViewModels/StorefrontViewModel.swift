//
//  StorefrontViewModel.swift
//  FeatureChat
//
//  The visible profile of a business and its places.
//

import Foundation

@MainActor
final class StorefrontViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var storefront: StorefrontProfile?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    @Published private(set) var isStartingConversation = false

    private let useCases: any BusinessDiscoveryUseCasesProtocol
    /// Opens the conversation with this business: asks the server for it, then brings it into the
    /// local chat list so the room can find who is on the other side.
    private let startConversationAction: (String) async throws -> ConversationType

    /// Turns the storefront's picks into a cart, through the latest card shared in the conversation.
    private let storefrontCart: (any StorefrontCartUseCaseProtocol)?

    init(business: BusinessSummary, useCases: any BusinessDiscoveryUseCasesProtocol,
         startConversation: @escaping (String) async throws -> ConversationType,
         storefrontCart: (any StorefrontCartUseCaseProtocol)? = nil) {
        self.business = business
        self.useCases = useCases
        self.startConversationAction = startConversation
        self.storefrontCart = storefrontCart
    }

    /// Where « Voir la demande » / « Ajouter à la demande » lands.
    enum PicksDestination {
        /// The cart, with the picks set: open the request screen.
        case request(conversationId: String, sharedMessageId: String, storefront: SharedStorefrontRef)
        /// No shared card yet, or the cart could not take the picks: open the conversation.
        case conversation(ConversationType, picksKept: Bool)
    }

    /// Opens or finds the conversation, then the cart of the latest shared card with `lines`.
    /// Falls back to the conversation when there is no card or the cart refuses the lines;
    /// `errorMessage` then says why.
    func sendPicks(_ lines: [CartLineInput], location: BusinessLocation?) async -> PicksDestination? {
        guard !isStartingConversation else { return nil }
        guard let storefrontCart else {
            return await startConversation().map { .conversation($0, picksKept: false) }
        }
        isStartingConversation = true
        defer { isStartingConversation = false }
        do {
            switch try await storefrontCart.request(fromPicks: lines, businessId: business.id) {
            case .cart(let conversationId, let sharedMessageId, let request):
                errorMessage = nil
                let storefront = request.storefront ?? SharedStorefrontRef(
                    businessId: business.id, locationId: location?.id ?? "", productRef: nil, provider: "")
                return .request(conversationId: conversationId, sharedMessageId: sharedMessageId, storefront: storefront)
            case .noSharedCard(let conversationId):
                errorMessage = BusinessStrings.picksNeedSharedCard
                return .conversation(.businessRoom(conversationId: conversationId, business: business), picksKept: false)
            }
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return nil
        }
    }

    /// A member of the business does not write to their own business.
    var canWriteToBusiness: Bool { business.role == nil }

    /// - Returns: the conversation to open, or nil when it could not be started (the error is set).
    func startConversation() async -> ConversationType? {
        guard !isStartingConversation else { return nil }
        isStartingConversation = true
        defer { isStartingConversation = false }
        do {
            let type = try await startConversationAction(business.id)
            errorMessage = nil
            return type
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return nil
        }
    }

    func load() async {
        isLoading = storefront == nil
        defer { isLoading = false }
        do {
            storefront = try await useCases.storefront(businessId: business.id)
            errorMessage = nil
        } catch {
            // A failed refresh must not wipe a profile that is already on screen.
            if storefront == nil { errorMessage = BusinessStrings.message(for: error) }
        }
    }

    func dismissError() { errorMessage = nil }
}

extension ConversationType {

    /// The room of this user's conversation with a business. The business is the peer shown until
    /// the list row (type `.business`, same name and logo) is on this device: the buyer sees only
    /// the business, never the merchant account behind it.
    static func businessRoom(conversationId: String, business: BusinessSummary) -> ConversationType {
        .direct(phoneNumber: "", conversationId: conversationId,
                peer: DirectChatPeer(name: business.displayName, avatar: business.logoURL ?? ""))
    }
}
