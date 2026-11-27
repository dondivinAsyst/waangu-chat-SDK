//
//  BusinessLocationsViewModel.swift
//  FeatureChat
//
//  The establishments of one business, with the form to add or edit one.
//

import Foundation

@MainActor
final class BusinessLocationsViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var locations: [BusinessLocation] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var errorMessage: String?

    private let useCases: any BusinessSpacesUseCasesProtocol
    private let defaultCountryCode: String

    init(business: BusinessSummary, useCases: any BusinessSpacesUseCasesProtocol, defaultCountryCode: String = "") {
        self.business = business
        self.useCases = useCases
        self.defaultCountryCode = defaultCountryCode
    }

    var isEmpty: Bool { locations.isEmpty && !isLoading && errorMessage == nil }

    func load() async {
        isLoading = locations.isEmpty
        defer { isLoading = false }
        do {
            locations = try await useCases.locations(businessId: business.id)
            errorMessage = nil
        } catch {
            // A failed refresh must not wipe a list that is already on screen.
            if locations.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }

    /// A blank form for a new place: the country and timezone of the device are suggested.
    func newDraft() -> LocationDraft {
        LocationDraft(countryCode: business.countryCode ?? defaultCountryCode,
                      timezone: TimeZone.current.identifier)
    }

    /// - Parameter location: the place being edited; nil creates a new one.
    /// - Returns: `true` when it was saved.
    func save(_ draft: LocationDraft, editing location: BusinessLocation?) async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            if let location {
                try await useCases.updateLocation(businessId: business.id, locationId: location.id, draft: draft)
            } else {
                try await useCases.createLocation(businessId: business.id, draft: draft)
            }
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return false
        }
    }

    func dismissError() { errorMessage = nil }
}
