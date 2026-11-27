//
//  BusinessSpacesUseCases.swift
//  FeatureChat
//
//  Business spaces, profile, locations and hours — what the screens call.
//  Grouped in one protocol: each method is one short step over the repository, and
//  a file per step would carry more boilerplate than logic.
//

import Foundation

protocol BusinessSpacesUseCasesProtocol: Sendable {
    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary>
    func categories() async throws -> [BusinessCategory]
    func createBusiness(_ draft: NewBusinessDraft) async throws
    func profile(businessId: String) async throws -> BusinessProfile
    func updateProfile(businessId: String, changes: BusinessProfileChanges) async throws
    func setPaused(businessId: String, paused: Bool) async throws
    func locations(businessId: String) async throws -> [BusinessLocation]
    func createLocation(businessId: String, draft: LocationDraft) async throws
    func updateLocation(businessId: String, locationId: String, draft: LocationDraft) async throws
    func hours(businessId: String, locationId: String) async throws -> OpeningHours
    func setHours(businessId: String, locationId: String, hours: OpeningHours) async throws
}

final class BusinessSpacesUseCases: BusinessSpacesUseCasesProtocol {

    private let repository: any BusinessRepositoryProtocol
    private let access: any BusinessAccessUseCaseProtocol

    init(repository: any BusinessRepositoryProtocol, access: any BusinessAccessUseCaseProtocol) {
        self.repository = repository
        self.access = access
    }

    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary> {
        try await repository.myBusinesses(limit: limit, offset: offset)
    }

    func categories() async throws -> [BusinessCategory] {
        // Only active ones are offered; the screen keeps the `code`, not the label.
        try await repository.categories().filter(\.isActive)
    }

    /// Creating a business makes its creator a member (`OWNER`): the kept membership
    /// is forgotten so the merchant layer shows up at once (task 2.7).
    func createBusiness(_ draft: NewBusinessDraft) async throws {
        if draft.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw BusinessError.invalidInput(field: "displayName")
        }
        if draft.countryCode.trimmingCharacters(in: .whitespaces).count != 2 {
            throw BusinessError.invalidInput(field: "countryCode")
        }
        try await repository.createBusiness(draft)
        await access.invalidate()
    }

    func profile(businessId: String) async throws -> BusinessProfile {
        try await repository.profile(businessId: businessId)
    }

    func updateProfile(businessId: String, changes: BusinessProfileChanges) async throws {
        try await repository.updateProfile(businessId: businessId, changes: changes)
    }

    func setPaused(businessId: String, paused: Bool) async throws {
        try await repository.setPaused(businessId: businessId, paused: paused)
    }

    func locations(businessId: String) async throws -> [BusinessLocation] {
        try await repository.locations(businessId: businessId)
    }

    func createLocation(businessId: String, draft: LocationDraft) async throws {
        try validate(draft)
        try await repository.createLocation(businessId: businessId, draft: draft)
    }

    func updateLocation(businessId: String, locationId: String, draft: LocationDraft) async throws {
        try validate(draft)
        try await repository.updateLocation(businessId: businessId, locationId: locationId, draft: draft)
    }

    func hours(businessId: String, locationId: String) async throws -> OpeningHours {
        try await repository.hours(businessId: businessId, locationId: locationId)
    }

    func setHours(businessId: String, locationId: String, hours: OpeningHours) async throws {
        guard !hours.timezone.isEmpty, OpeningHoursValidator.isValid(hours.intervals) else {
            throw BusinessError.invalidInput(field: "hours")
        }
        try await repository.setHours(businessId: businessId, locationId: locationId, hours: hours)
    }

    private func validate(_ draft: LocationDraft) throws {
        if draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw BusinessError.invalidInput(field: "name")
        }
        if draft.countryCode.trimmingCharacters(in: .whitespaces).count != 2 {
            throw BusinessError.invalidInput(field: "countryCode")
        }
    }
}
