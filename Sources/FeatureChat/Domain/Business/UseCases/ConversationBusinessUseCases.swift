//
//  ConversationBusinessUseCases.swift
//  FeatureChat
//
//  The businesses of a conversation, and writing to a business from its storefront.
//

import Foundation

/// A business of a conversation, with what the signed-in user may do for it.
struct ConversationBusiness: Identifiable, Equatable, Sendable {
    let summary: BusinessSummary
    /// The places whose received requests this user may handle: empty for a customer.
    let handledLocations: [BusinessLocation]

    var id: String { summary.id }
}

protocol ConversationBusinessUseCasesProtocol: Sendable {
    func businessIds(conversationId: String) async throws -> [String]
    func businesses(conversationId: String) async throws -> [ConversationBusiness]
    func conversationId(withBusiness businessId: String) async throws -> String
}

struct ConversationBusinessUseCases: ConversationBusinessUseCasesProtocol {

    private let repository: any ConversationCommerceRepositoryProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol
    private let discovery: any BusinessDiscoveryUseCasesProtocol

    init(repository: any ConversationCommerceRepositoryProtocol, spaces: any BusinessSpacesUseCasesProtocol,
         discovery: any BusinessDiscoveryUseCasesProtocol) {
        self.repository = repository
        self.spaces = spaces
        self.discovery = discovery
    }

    func businessIds(conversationId: String) async throws -> [String] {
        try await repository.businessIds(conversationId: conversationId)
    }

    /// Each business of the conversation with its name. When the user is a member whose role
    /// decides requests, the places that role covers are added: those are the places whose received
    /// requests they may open. A business that cannot be read is left out rather than shown blank.
    func businesses(conversationId: String) async throws -> [ConversationBusiness] {
        let ids = try await repository.businessIds(conversationId: conversationId)
        guard !ids.isEmpty else { return [] }
        let mine = (try? await spaces.myBusinesses(limit: 50, offset: 0).items) ?? []
        var rows: [ConversationBusiness] = []
        for id in ids {
            if let own = mine.first(where: { $0.id == id }) {
                var places: [BusinessLocation] = []
                if own.role?.allows(.decideOrderRequests) == true {
                    places = (try? await spaces.locations(businessId: id)) ?? []
                }
                rows.append(ConversationBusiness(summary: own, handledLocations: places))
            } else if let storefront = try? await discovery.storefront(businessId: id) {
                rows.append(ConversationBusiness(
                    summary: BusinessSummary(id: id, displayName: storefront.business.displayName,
                                             logoURL: storefront.business.logoURL),
                    handledLocations: []))
            }
        }
        return rows
    }

    func conversationId(withBusiness businessId: String) async throws -> String {
        try await repository.conversationId(withBusiness: businessId)
    }
}
