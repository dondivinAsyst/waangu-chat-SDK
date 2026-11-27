//
//  BusinessSharingUseCases.swift
//  FeatureChat
//
//  Sharing a product or a whole catalog in a conversation, and reading the card of a share.
//

import Foundation

protocol BusinessSharingUseCasesProtocol: Sendable {

    /// `codeMessage` is a new lowercase UUID, kept by the caller across retries of the same share.
    func shareProduct(conversationId: String, business: BusinessSummary, location: BusinessLocation,
                      provider: CommerceProvider, product: CatalogProduct, codeMessage: String) async throws

    func shareStorefront(conversationId: String, business: BusinessSummary, location: BusinessLocation,
                         provider: CommerceProvider, text: String, codeMessage: String) async throws

    func card(conversationId: String, codeMessage: String) async throws -> SharedCard
}

final class BusinessSharingUseCases: BusinessSharingUseCasesProtocol {

    private let repository: any ConversationCommerceRepositoryProtocol

    init(repository: any ConversationCommerceRepositoryProtocol) {
        self.repository = repository
    }

    func shareProduct(conversationId: String, business: BusinessSummary, location: BusinessLocation,
                      provider: CommerceProvider, product: CatalogProduct, codeMessage: String) async throws {
        try requireShareRole(business)
        try await repository.shareProduct(
            conversationId: conversationId, businessId: business.id, locationId: location.id,
            provider: provider.code, productRef: product.productRef, codeMessage: codeMessage)
    }

    func shareStorefront(conversationId: String, business: BusinessSummary, location: BusinessLocation,
                         provider: CommerceProvider, text: String, codeMessage: String) async throws {
        try requireShareRole(business)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw BusinessError.invalidInput(field: "shareText") }
        try await repository.shareStorefront(
            conversationId: conversationId, businessId: business.id, locationId: location.id,
            provider: provider.code, codeMessage: codeMessage, text: trimmed)
    }

    func card(conversationId: String, codeMessage: String) async throws -> SharedCard {
        try await repository.sharedCard(conversationId: conversationId, codeMessage: codeMessage)
    }

    /// `OWNER`, `ADMIN` and `STAFF` may share (§2, BUSINESS-19.1). The server still decides.
    private func requireShareRole(_ business: BusinessSummary) throws {
        guard business.role?.allows(.readCatalogAndShare) == true else { throw BusinessError.forbidden }
    }
}
