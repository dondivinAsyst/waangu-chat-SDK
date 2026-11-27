//
//  BusinessTeamUseCases.swift
//  FeatureChat
//
//  Team invitations, sent and received. Grouped, like `BusinessSpacesUseCases`.
//

import Foundation

protocol BusinessTeamUseCasesProtocol: Sendable {
    func members(businessId: String) async throws -> [BusinessMember]
    /// The caller's role decides: see `BusinessRole.canManageMember(holding:)` and `invitable(by:)`.
    func changeRole(businessId: String, managerRole: BusinessRole?, member: BusinessMember, to role: BusinessRole) async throws
    func remove(businessId: String, managerRole: BusinessRole?, member: BusinessMember) async throws
    func sentInvitations(businessId: String) async throws -> [BusinessInvitation]
    /// `inviterRole` is the role of the person inviting: it decides which roles they may attribute.
    func invite(businessId: String, inviterRole: BusinessRole?, userId: String, role: BusinessRole,
                locationId: String?) async throws
    func cancelInvitation(businessId: String, invitationId: String) async throws
    /// Received invitations that are still pending.
    func pendingInvitations() async throws -> [BusinessInvitation]
    func accept(_ invitation: BusinessInvitation) async throws
    func decline(_ invitation: BusinessInvitation) async throws
}

final class BusinessTeamUseCases: BusinessTeamUseCasesProtocol {

    private let repository: any BusinessRepositoryProtocol
    private let access: any BusinessAccessUseCaseProtocol

    init(repository: any BusinessRepositoryProtocol, access: any BusinessAccessUseCaseProtocol) {
        self.repository = repository
        self.access = access
    }

    func members(businessId: String) async throws -> [BusinessMember] {
        try await repository.members(businessId: businessId)
    }

    func changeRole(businessId: String, managerRole: BusinessRole?, member: BusinessMember,
                    to role: BusinessRole) async throws {
        guard managerRole?.canManageMember(holding: member.role) == true else { throw BusinessError.forbidden }
        // The role given is one this manager may attribute (never `OWNER`; `ADMIN` only by the owner).
        guard BusinessRole.invitable(by: managerRole).contains(role) else {
            throw BusinessError.invalidInput(field: "memberRole")
        }
        try await repository.changeMemberRole(businessId: businessId, memberId: member.id, role: role)
    }

    func remove(businessId: String, managerRole: BusinessRole?, member: BusinessMember) async throws {
        guard managerRole?.canManageMember(holding: member.role) == true else { throw BusinessError.forbidden }
        try await repository.removeMember(businessId: businessId, memberId: member.id)
    }

    func sentInvitations(businessId: String) async throws -> [BusinessInvitation] {
        try await repository.sentInvitations(businessId: businessId)
    }

    func invite(businessId: String, inviterRole: BusinessRole?, userId: String, role: BusinessRole,
                locationId: String?) async throws {
        // Only `OWNER` and `ADMIN` invite; the owner role is never offered and only the owner may
        // attribute `ADMIN`. A role outside what this inviter may give is refused here.
        guard inviterRole?.allows(.manageInvitations) == true else { throw BusinessError.forbidden }
        guard BusinessRole.invitable(by: inviterRole).contains(role), !userId.isEmpty else {
            throw BusinessError.invalidInput(field: "invitation")
        }
        try await repository.invite(businessId: businessId, userId: userId, role: role, locationId: locationId)
    }

    func cancelInvitation(businessId: String, invitationId: String) async throws {
        try await repository.cancelInvitation(businessId: businessId, invitationId: invitationId)
    }

    func pendingInvitations() async throws -> [BusinessInvitation] {
        try await repository.myInvitations().filter(\.isPending)
    }

    /// Accepting makes the user a member: the kept membership is forgotten so the merchant
    /// layer shows up at once (task 2.7).
    func accept(_ invitation: BusinessInvitation) async throws {
        try await repository.acceptInvitation(invitationId: invitation.id)
        await access.invalidate()
    }

    func decline(_ invitation: BusinessInvitation) async throws {
        try await repository.declineInvitation(invitationId: invitation.id)
    }
}
