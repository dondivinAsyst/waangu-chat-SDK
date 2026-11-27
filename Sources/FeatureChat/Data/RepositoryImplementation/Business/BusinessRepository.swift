//
//  BusinessRepository.swift
//  FeatureChat
//
//  Remote-backed, no local table: businesses are small and cheap to refetch, like communities.
//

import Foundation
import WaanguCoreKit

actor BusinessRepository: BusinessRepositoryProtocol {

    private let remoteDataSource: RemoteBusinessIdentityDataSourceProtocol
    private let logger: any AppLoggerProtocol

    init(remoteDataSource: RemoteBusinessIdentityDataSourceProtocol, logger: any AppLoggerProtocol) {
        self.remoteDataSource = remoteDataSource
        self.logger = logger
    }

    // MARK: - Spaces

    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary> {
        try await run("myBusinesses") {
            let dto = try await remoteDataSource.myBusinesses(limit: limit, offset: offset)
            return BusinessPageMapper.offsetPage(
                dto, requestedLimit: limit, requestedOffset: offset, transform: BusinessMapper.toDomain)
        }
    }

    func categories() async throws -> [BusinessCategory] {
        try await run("categories") {
            try await remoteDataSource.categories().compactMap(BusinessMapper.toDomain)
        }
    }

    func createBusiness(_ draft: NewBusinessDraft) async throws {
        try await run("createBusiness", isWrite: true) {
            try await remoteDataSource.createBusiness(BusinessMapper.request(draft))
        }
    }

    func profile(businessId: String) async throws -> BusinessProfile {
        try await run("profile") {
            BusinessMapper.profile(try await remoteDataSource.business(businessId: businessId))
        }
    }

    func updateProfile(businessId: String, changes: BusinessProfileChanges) async throws {
        try await run("updateProfile", isWrite: true) {
            try await remoteDataSource.updateBusiness(businessId: businessId, BusinessMapper.request(changes))
        }
    }

    func setPaused(businessId: String, paused: Bool) async throws {
        try await run("setPaused", isWrite: true) {
            try await remoteDataSource.setStatus(businessId: businessId, BusinessStatusRequest(paused: paused))
        }
    }

    // MARK: - Locations and hours

    func locations(businessId: String) async throws -> [BusinessLocation] {
        try await run("locations") {
            try await remoteDataSource.locations(businessId: businessId).items?.compactMap(BusinessMapper.toDomain) ?? []
        }
    }

    func createLocation(businessId: String, draft: LocationDraft) async throws {
        try await run("createLocation", isWrite: true) {
            try await remoteDataSource.createLocation(businessId: businessId, BusinessMapper.createRequest(draft))
        }
    }

    func updateLocation(businessId: String, locationId: String, draft: LocationDraft) async throws {
        try await run("updateLocation", isWrite: true) {
            try await remoteDataSource.updateLocation(
                businessId: businessId, locationId: locationId, BusinessMapper.updateRequest(draft))
        }
    }

    func hours(businessId: String, locationId: String) async throws -> OpeningHours {
        try await run("hours") {
            let dto = try await remoteDataSource.hours(businessId: businessId, locationId: locationId)
            guard let hours = BusinessMapper.hours(dto) else {
                throw BusinessError.server(code: nil, message: "hours without timezone")
            }
            return hours
        }
    }

    func setHours(businessId: String, locationId: String, hours: OpeningHours) async throws {
        try await run("setHours", isWrite: true) {
            try await remoteDataSource.setHours(
                businessId: businessId, locationId: locationId, BusinessMapper.request(hours))
        }
    }

    // MARK: - Team and invitations

    func members(businessId: String) async throws -> [BusinessMember] {
        try await run("members") {
            var all: [BusinessMember] = []
            var offset = 0
            while true {
                let page = try await remoteDataSource.members(businessId: businessId, limit: 50, offset: offset)
                all += (page.items ?? []).compactMap(BusinessMapper.toDomain)
                guard page.pagination?.hasMore == true else { break }
                offset += page.pagination?.limit ?? 50
            }
            return all
        }
    }

    func changeMemberRole(businessId: String, memberId: String, role: BusinessRole) async throws {
        try await run("changeMemberRole", isWrite: true) {
            try await remoteDataSource.updateMember(
                businessId: businessId, memberId: memberId, UpdateBusinessMemberRoleRequest(role: role.rawValue))
        }
    }

    func removeMember(businessId: String, memberId: String) async throws {
        try await run("removeMember", isWrite: true) {
            try await remoteDataSource.removeMember(businessId: businessId, memberId: memberId)
        }
    }

    func sentInvitations(businessId: String) async throws -> [BusinessInvitation] {
        try await run("sentInvitations") {
            try await remoteDataSource.invitations(businessId: businessId).items?
                .compactMap(BusinessMapper.toDomain) ?? []
        }
    }

    func invite(businessId: String, userId: String, role: BusinessRole, locationId: String?) async throws {
        try await run("invite", isWrite: true) {
            try await remoteDataSource.invite(businessId: businessId, CreateBusinessInvitationRequest(
                userId: userId, role: role.rawValue, locationId: locationId))
        }
    }

    func cancelInvitation(businessId: String, invitationId: String) async throws {
        try await run("cancelInvitation", isWrite: true) {
            try await remoteDataSource.cancelInvitation(businessId: businessId, invitationId: invitationId)
        }
    }

    func myInvitations() async throws -> [BusinessInvitation] {
        try await run("myInvitations") {
            try await remoteDataSource.myInvitations().items?.compactMap(BusinessMapper.toDomain) ?? []
        }
    }

    func acceptInvitation(invitationId: String) async throws {
        try await run("acceptInvitation", isWrite: true) {
            try await remoteDataSource.acceptInvitation(invitationId: invitationId)
        }
    }

    func declineInvitation(invitationId: String) async throws {
        try await run("declineInvitation", isWrite: true) {
            try await remoteDataSource.declineInvitation(invitationId: invitationId)
        }
    }

    // MARK: - Storefront, directory, contact link

    func setStorefront(businessId: String, published: Bool) async throws -> Bool {
        try await run("setStorefront", isWrite: true) {
            try await remoteDataSource.setStorefront(
                businessId: businessId, StorefrontVisibilityRequest(published: published)).published
        }
    }

    func setDirectory(businessId: String, listed: Bool) async throws -> Bool {
        try await run("setDirectory", isWrite: true) {
            try await remoteDataSource.setDirectory(
                businessId: businessId, DirectoryListingRequest(listed: listed)).listed
        }
    }

    func contactLink(businessId: String, target: ContactLinkTarget, text: String?) async throws -> BusinessContactLink {
        try await run("contactLink") {
            BusinessMapper.toDomain(try await remoteDataSource.contactLink(
                businessId: businessId, target: target.rawValue, text: text))
        }
    }

    // MARK: - Discovery (buyer)

    func directory(query: String?, category: String?, limit: Int, offset: Int) async throws
        -> BusinessOffsetPage<BusinessSummary> {
        try await run("directory") {
            let dto = try await remoteDataSource.directory(
                query: query, category: category, limit: limit, offset: offset)
            return BusinessPageMapper.offsetPage(
                dto, requestedLimit: limit, requestedOffset: offset, transform: BusinessMapper.toDomain)
        }
    }

    func storefront(businessId: String) async throws -> StorefrontProfile {
        try await run("storefront") {
            // The nested places come first-page only; a business has few, and the contract
            // shows them inside the profile (§8.2).
            let dto = try await remoteDataSource.storefront(businessId: businessId, limit: nil, offset: nil)
            return StorefrontProfile(
                business: BusinessMapper.profile(dto),
                locations: dto.locations?.items?.compactMap(BusinessMapper.toDomain) ?? [])
        }
    }

    func storefrontLocation(businessId: String, locationId: String) async throws -> BusinessLocation {
        try await run("storefrontLocation") {
            let dto = try await remoteDataSource.storefrontLocation(businessId: businessId, locationId: locationId)
            guard let location = BusinessMapper.toDomain(dto) else {
                throw BusinessError.server(code: nil, message: "location without id")
            }
            return location
        }
    }

    // MARK: - Failure

    /// Runs one call and reports any failure as a `BusinessError`, after logging it.
    private func run<T>(_ context: String, isWrite: Bool = false, _ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch {
            let mapped = BusinessErrorMapper.map(error, isWrite: isWrite)
            await logger.log("Business \(context) failed: \(mapped)", level: .error)
            throw mapped
        }
    }
}
