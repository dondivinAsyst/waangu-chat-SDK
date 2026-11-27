//
//  ShareToConversationViewModel.swift
//  FeatureChat
//
//  « Partager » from the business home (design v5 · S8): the business's places and the
//  conversations it is part of (the team inbox already on this device), then the share of the
//  storefront or of a product in one of them. Sharing is only allowed where the business is a
//  participant; the server checks it again.
//

import Foundation

@MainActor
final class ShareToConversationViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var locations: [BusinessLocation] = []
    @Published private(set) var conversations: [DiscussionChatItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSending = false
    @Published private(set) var sentNotice: String?
    @Published var errorMessage: String?

    private let spaces: any BusinessSpacesUseCasesProtocol
    private let inbox: any BusinessInboxUseCasesProtocol
    private let sharing: any BusinessSharingUseCasesProtocol
    /// Kept across retries of the same share, renewed after a success (contract: idempotent send).
    private var codeMessage = UUID().uuidString.lowercased()

    init(business: BusinessSummary, spaces: any BusinessSpacesUseCasesProtocol,
         inbox: any BusinessInboxUseCasesProtocol, sharing: any BusinessSharingUseCasesProtocol) {
        self.business = business
        self.spaces = spaces
        self.inbox = inbox
        self.sharing = sharing
    }

    /// The first place: its catalog gives the products and the provider.
    var firstLocation: BusinessLocation? { locations.first }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        conversations = await inbox.cachedDiscussions(business: business)
        do {
            locations = try await spaces.locations(businessId: business.id)
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// Shares the storefront (`product == nil`) or a product in the chosen conversation.
    /// - Returns: `true` once the server accepted it.
    func share(product: CatalogProduct?, provider: CommerceProvider?, conversationId: String) async -> Bool {
        guard !isSending, let location = firstLocation, let provider else { return false }
        isSending = true
        defer { isSending = false }
        do {
            if let product {
                try await sharing.shareProduct(conversationId: conversationId, business: business, location: location,
                                               provider: provider, product: product, codeMessage: codeMessage)
            } else {
                try await sharing.shareStorefront(conversationId: conversationId, business: business, location: location,
                                                  provider: provider, text: BusinessStrings.storefrontShareText(business.displayName),
                                                  codeMessage: codeMessage)
            }
            codeMessage = UUID().uuidString.lowercased()
            errorMessage = nil
            sentNotice = BusinessStrings.sharedInConversation
            return true
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return false
        }
    }

    func dismissNotice() { sentNotice = nil }
    func dismissError() { errorMessage = nil }
}
