//
//  BusinessInboxUseCases.swift
//  FeatureChat
//
//  The team inbox: who may use it, and the loss of access.
//

import Foundation

protocol BusinessInboxUseCasesProtocol: Sendable {
    func cachedDiscussions(business: BusinessSummary) async -> [DiscussionChatItem]
    func discussions(business: BusinessSummary) async throws -> [DiscussionChatItem]
    func refreshMessages(business: BusinessSummary, conversationId: String) async throws
    func reply(business: BusinessSummary, conversationId: String, text: String) async throws
    /// This user's conversation with a business, named after the business (any account may write).
    func markConversation(_ conversationId: String, writingTo business: BusinessSummary) async
}

struct BusinessInboxUseCases: BusinessInboxUseCasesProtocol {

    private let repository: any BusinessInboxRepositoryProtocol

    init(repository: any BusinessInboxRepositoryProtocol) {
        self.repository = repository
    }

    func cachedDiscussions(business: BusinessSummary) async -> [DiscussionChatItem] {
        guard business.role?.allows(.useTeamInbox) == true else { return [] }
        return await repository.discussions(businessId: business.id)
    }

    func discussions(business: BusinessSummary) async throws -> [DiscussionChatItem] {
        try guardAccess(business)
        try await guarded(business) { try await repository.refreshConversations(businessId: business.id) }
        return await repository.discussions(businessId: business.id)
    }

    func refreshMessages(business: BusinessSummary, conversationId: String) async throws {
        try guardAccess(business)
        try await guarded(business) {
            try await repository.refreshMessages(businessId: business.id, conversationId: conversationId)
        }
    }

    /// A failed reply stays in the thread (state `failed`).
    func reply(business: BusinessSummary, conversationId: String, text: String) async throws {
        try guardAccess(business)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw BusinessError.invalidInput(field: "text") }
        try await guarded(business) {
            try await repository.reply(businessId: business.id, conversationId: conversationId,
                                       codeMessage: UUID().uuidString.lowercased(), text: trimmed)
        }
    }

    func markConversation(_ conversationId: String, writingTo business: BusinessSummary) async {
        await repository.markConversation(conversationId, writingTo: business)
    }

    /// `OWNER`, `ADMIN` and `STAFF` only; any other role never reaches the server.
    private func guardAccess(_ business: BusinessSummary) throws {
        guard business.role?.allows(.useTeamInbox) == true else { throw BusinessError.forbidden }
    }

    /// A `403` ends access (removed, role changed, business paused): the local rows go.
    private func guarded(_ business: BusinessSummary, _ operation: () async throws -> Void) async throws {
        do {
            try await operation()
        } catch BusinessError.forbidden {
            await repository.purge(businessId: business.id)
            throw BusinessError.forbidden
        }
    }
}
