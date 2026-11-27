//
//  StorefrontLocationViewModel.swift
//  FeatureChat
//
//  The address and opening hours of one place, as a buyer sees them.
//

import Foundation

@MainActor
final class StorefrontLocationViewModel: ObservableObject {

    let business: BusinessSummary
    /// What the storefront already showed; replaced by the fresh read.
    @Published private(set) var location: BusinessLocation
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let useCases: any BusinessDiscoveryUseCasesProtocol

    init(business: BusinessSummary, location: BusinessLocation, useCases: any BusinessDiscoveryUseCasesProtocol) {
        self.business = business
        self.location = location
        self.useCases = useCases
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            location = try await useCases.location(businessId: business.id, locationId: location.id)
            errorMessage = nil
        } catch {
            // The profile's own copy stays on screen when the refresh fails.
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
