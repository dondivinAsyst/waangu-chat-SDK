//
//  BusinessShareViewModel.swift
//  FeatureChat
//
//  The first steps of sharing from the composer: which business, then which place.
//

import Foundation

@MainActor
final class BusinessShareViewModel: ObservableObject {

    @Published private(set) var businesses: [BusinessSummary] = []
    @Published private(set) var locations: [BusinessLocation] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let spaces: any BusinessSpacesUseCasesProtocol

    init(spaces: any BusinessSpacesUseCasesProtocol) {
        self.spaces = spaces
    }

    /// Only the businesses where this member's role may share (`OWNER`, `ADMIN`, `STAFF`).
    func loadBusinesses() async {
        isLoading = true
        defer { isLoading = false }
        do {
            var all: [BusinessSummary] = []
            var offset: Int? = 0
            while let next = offset {
                let page = try await spaces.myBusinesses(limit: 25, offset: next)
                all += page.items
                offset = page.nextOffset
            }
            businesses = all.filter { $0.role?.allows(.readCatalogAndShare) == true }
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func loadLocations(of business: BusinessSummary) async {
        isLoading = true
        defer { isLoading = false }
        do {
            locations = try await spaces.locations(businessId: business.id).filter(\.isActive)
            errorMessage = nil
        } catch {
            locations = []
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
