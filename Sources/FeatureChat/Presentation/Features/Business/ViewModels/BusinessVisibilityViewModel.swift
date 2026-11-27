//
//  BusinessVisibilityViewModel.swift
//  FeatureChat
//
//  Publishing the storefront and listing the business in the directory.
//

import Foundation

@MainActor
final class BusinessVisibilityViewModel: ObservableObject {

    let business: BusinessSummary

    /// The current state: read from the management profile when the screen opens, then what the
    /// server last answered. `nil` when it could not be read: both actions are then offered.
    @Published private(set) var storefrontPublished: Bool?
    @Published private(set) var directoryListed: Bool?
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    private let useCases: any BusinessStorefrontUseCasesProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol

    init(business: BusinessSummary, useCases: any BusinessStorefrontUseCasesProtocol,
         spaces: any BusinessSpacesUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
        self.spaces = spaces
    }

    /// Reads the current state of the two switches from the management profile (`GET B`). A failed
    /// read leaves them unknown, and the screen then offers both actions.
    func load() async {
        guard let profile = try? await spaces.profile(businessId: business.id) else { return }
        storefrontPublished = profile.storefrontPublished
        directoryListed = profile.directoryListed
    }

    func setStorefront(published: Bool) async {
        await run { self.storefrontPublished = try await self.useCases.setStorefront(
            businessId: self.business.id, published: published) }
    }

    func setDirectory(listed: Bool) async {
        await run { self.directoryListed = try await self.useCases.setDirectory(
            businessId: self.business.id, listed: listed) }
    }

    func dismissError() { errorMessage = nil }

    private func run(_ action: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }
}
