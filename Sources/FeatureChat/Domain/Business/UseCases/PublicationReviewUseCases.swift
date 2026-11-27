//
//  PublicationReviewUseCases.swift
//  FeatureChat
//
//  Which provider reviews a business, and showing or hiding its publications.
//

import Foundation

/// The provider to review with, or why there is none.
enum ProviderChoice: Equatable, Sendable {
    case available(CommerceProvider)
    /// No provider offers the review. `blockers` are the server's own reasons, shown as written.
    case unavailable(blockers: [String])
}

protocol PublicationReviewUseCasesProtocol: Sendable {
    /// The provider that offers the publication review (`catalogReview`).
    func reviewProvider() async throws -> ProviderChoice

    func publications(businessId: String, provider: CommerceProvider, locationId: String,
                      cursor: String?) async throws -> BusinessCursorPage<CommercePublication>

    func setVisible(businessId: String, provider: CommerceProvider, locationId: String,
                    publication: CommercePublication, visible: Bool) async throws -> CommercePublication
}

final class PublicationReviewUseCases: PublicationReviewUseCasesProtocol {

    /// What a provider must implement for the review (contract §7 names the capability).
    static let reviewCapability = "catalogReview"
    static let pageSize = 25

    private let repository: any CommerceRepositoryProtocol

    init(repository: any CommerceRepositoryProtocol) {
        self.repository = repository
    }

    func reviewProvider() async throws -> ProviderChoice {
        let providers = try await repository.providers()
        if let provider = providers.first(where: { $0.supports(Self.reviewCapability) }) {
            return .available(provider)
        }
        return .unavailable(blockers: providers.flatMap(\.blockers))
    }

    func publications(businessId: String, provider: CommerceProvider, locationId: String,
                      cursor: String?) async throws -> BusinessCursorPage<CommercePublication> {
        try await repository.publications(
            businessId: businessId, provider: provider.code, locationId: locationId,
            limit: Self.pageSize, cursor: cursor)
    }

    func setVisible(businessId: String, provider: CommerceProvider, locationId: String,
                    publication: CommercePublication, visible: Bool) async throws -> CommercePublication {
        let now = try await repository.setPublicationVisible(
            businessId: businessId, provider: provider.code, locationId: locationId,
            publicationRef: publication.publicationRef, visible: visible)
        return CommercePublication(publicationRef: publication.publicationRef,
                                   productRef: publication.productRef, title: publication.title, isVisible: now)
    }
}
