//
//  BusinessDiscoveryUseCases.swift
//  FeatureChat
//
//  The buyer side of Identity: search the directory, read a storefront and its places.
//

import Foundation

protocol BusinessDiscoveryUseCasesProtocol: Sendable {
    func search(query: String, category: String?, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary>
    func categories() async throws -> [BusinessCategory]
    func storefront(businessId: String) async throws -> StorefrontProfile
    func location(businessId: String, locationId: String) async throws -> BusinessLocation
}

final class BusinessDiscoveryUseCases: BusinessDiscoveryUseCasesProtocol {

    static let pageSize = 25

    private let repository: any BusinessRepositoryProtocol

    init(repository: any BusinessRepositoryProtocol) {
        self.repository = repository
    }

    /// An empty search or category is not sent: it would filter on nothing.
    func search(query: String, category: String?, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary> {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = category?.trimmingCharacters(in: .whitespaces)
        return try await repository.directory(
            query: text.isEmpty ? nil : text, category: (code?.isEmpty ?? true) ? nil : code,
            limit: Self.pageSize, offset: offset)
    }

    func categories() async throws -> [BusinessCategory] {
        try await repository.categories().filter(\.isActive)
    }

    func storefront(businessId: String) async throws -> StorefrontProfile {
        try await repository.storefront(businessId: businessId)
    }

    func location(businessId: String, locationId: String) async throws -> BusinessLocation {
        try await repository.storefrontLocation(businessId: businessId, locationId: locationId)
    }
}
