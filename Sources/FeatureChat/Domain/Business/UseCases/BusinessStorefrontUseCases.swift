//
//  BusinessStorefrontUseCases.swift
//  FeatureChat
//
//  Publishing the storefront, the directory listing and the contact link.
//

import Foundation

protocol BusinessStorefrontUseCasesProtocol: Sendable {
    func setStorefront(businessId: String, published: Bool) async throws -> Bool
    func setDirectory(businessId: String, listed: Bool) async throws -> Bool
    func contactLink(businessId: String, target: ContactLinkTarget, text: String?) async throws -> BusinessContactLink
}

final class BusinessStorefrontUseCases: BusinessStorefrontUseCasesProtocol {

    private let repository: any BusinessRepositoryProtocol

    init(repository: any BusinessRepositoryProtocol) {
        self.repository = repository
    }

    func setStorefront(businessId: String, published: Bool) async throws -> Bool {
        try await repository.setStorefront(businessId: businessId, published: published)
    }

    func setDirectory(businessId: String, listed: Bool) async throws -> Bool {
        try await repository.setDirectory(businessId: businessId, listed: listed)
    }

    /// The prefilled message is at most 200 characters; an empty one is not sent.
    func contactLink(businessId: String, target: ContactLinkTarget, text: String?) async throws -> BusinessContactLink {
        let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let trimmed, trimmed.count > businessContactLinkMaxTextLength {
            throw BusinessError.invalidInput(field: "text")
        }
        return try await repository.contactLink(
            businessId: businessId, target: target, text: (trimmed?.isEmpty ?? true) ? nil : trimmed)
    }
}
