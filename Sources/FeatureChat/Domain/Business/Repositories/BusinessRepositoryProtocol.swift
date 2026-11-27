//
//  BusinessRepositoryProtocol.swift
//  FeatureChat
//
//  Businesses as the domain sees them (Identity). Failures are `BusinessError`,
//  never a transport error. Grows with each phase that needs a new read or write.
//

import Foundation

protocol BusinessRepositoryProtocol: Sendable {

    // MARK: Spaces

    /// The businesses this user belongs to, with their role in each.
    /// Next page: `page.nextOffset`.
    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPage<BusinessSummary>

    /// The active categories, read when a form opens.
    func categories() async throws -> [BusinessCategory]

    /// The contract does not show the new business in the response: read the list again.
    func createBusiness(_ draft: NewBusinessDraft) async throws

    func profile(businessId: String) async throws -> BusinessProfile
    func updateProfile(businessId: String, changes: BusinessProfileChanges) async throws

    /// Owner only. The contract gives no way to read the current state.
    func setPaused(businessId: String, paused: Bool) async throws

    // MARK: Locations and hours

    func locations(businessId: String) async throws -> [BusinessLocation]
    func createLocation(businessId: String, draft: LocationDraft) async throws
    func updateLocation(businessId: String, locationId: String, draft: LocationDraft) async throws
    func hours(businessId: String, locationId: String) async throws -> OpeningHours
    func setHours(businessId: String, locationId: String, hours: OpeningHours) async throws

    // MARK: Team and invitations

    /// Every member the caller may see (a member limited to one place sees only their own row).
    func members(businessId: String) async throws -> [BusinessMember]
    func changeMemberRole(businessId: String, memberId: String, role: BusinessRole) async throws
    func removeMember(businessId: String, memberId: String) async throws
    func sentInvitations(businessId: String) async throws -> [BusinessInvitation]
    func invite(businessId: String, userId: String, role: BusinessRole, locationId: String?) async throws
    func cancelInvitation(businessId: String, invitationId: String) async throws
    func myInvitations() async throws -> [BusinessInvitation]
    func acceptInvitation(invitationId: String) async throws
    func declineInvitation(invitationId: String) async throws

    // MARK: Storefront, directory, contact link

    /// - Returns: whether the storefront is published after the call.
    func setStorefront(businessId: String, published: Bool) async throws -> Bool
    /// - Returns: whether the business is listed in the directory after the call.
    func setDirectory(businessId: String, listed: Bool) async throws -> Bool
    func contactLink(businessId: String, target: ContactLinkTarget, text: String?) async throws -> BusinessContactLink

    // MARK: Discovery (buyer)

    func directory(query: String?, category: String?, limit: Int, offset: Int) async throws
        -> BusinessOffsetPage<BusinessSummary>
    func storefront(businessId: String) async throws -> StorefrontProfile
    func storefrontLocation(businessId: String, locationId: String) async throws -> BusinessLocation
}
