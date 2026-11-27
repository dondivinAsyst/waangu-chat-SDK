//
//  BusinessTeamViewModel.swift
//  FeatureChat
//
//  The invitations a business has sent, and the way to invite a contact.
//

import Foundation

@MainActor
final class BusinessTeamViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var members: [BusinessMember] = []
    /// Names by user id, from the user's own contacts: the members list carries none (backend B1).
    @Published private(set) var memberNames: [String: String] = [:]
    @Published private(set) var invitations: [BusinessInvitation] = []
    @Published private(set) var contacts: [WaanguContact] = []
    @Published private(set) var locations: [BusinessLocation] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    private let team: any BusinessTeamUseCasesProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol
    private let contactUseCases: any ContactsUseCasesProtocol

    init(business: BusinessSummary, team: any BusinessTeamUseCasesProtocol,
         spaces: any BusinessSpacesUseCasesProtocol, contactUseCases: any ContactsUseCasesProtocol) {
        self.business = business
        self.team = team
        self.spaces = spaces
        self.contactUseCases = contactUseCases
    }

    /// Invite, list the invitations sent, cancel one: `OWNER` and `ADMIN` only.
    var canManageInvitations: Bool { business.role?.allows(.manageInvitations) ?? false }

    /// The roles this member may attribute (an `ADMIN` can only attribute the two below it).
    var invitableRoles: [BusinessRole] { BusinessRole.invitable(by: business.role) }

    /// Any member reads the team (one limited to a place sees only their own row); the invitations
    /// are read only by who manages them.
    func load() async {
        isLoading = members.isEmpty && invitations.isEmpty
        defer { isLoading = false }
        await loadNames()
        if locations.isEmpty { locations = (try? await spaces.locations(businessId: business.id)) ?? [] }
        do {
            members = try await team.members(businessId: business.id)
            errorMessage = nil
        } catch {
            if members.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
        guard canManageInvitations else { return }
        if let sent = try? await team.sentInvitations(businessId: business.id) {
            invitations = sent.filter(\.isPending)
        }
    }

    /// What to call a member: the contact's name, "Vous" for the signed-in user, else the role.
    func displayName(of member: BusinessMember) -> String {
        if member.userId == CurrentSessionInfo.shared.userId { return BusinessStrings.you }
        return memberNames[member.userId] ?? BusinessStrings.unnamedMember(BusinessStrings.role(member.role))
    }

    /// The place a member is limited to, or "whole business".
    func placeName(of member: BusinessMember) -> String {
        guard let id = member.locationId else { return BusinessStrings.allLocations }
        return locations.first { $0.id == id }?.name ?? BusinessStrings.fieldLocation
    }

    /// Whether this member may change this other member's role or remove them.
    func canManage(_ member: BusinessMember) -> Bool {
        business.role?.canManageMember(holding: member.role) ?? false
    }

    /// The roles the signed-in member may give.
    var assignableRoles: [BusinessRole] { BusinessRole.invitable(by: business.role) }

    func changeRole(of member: BusinessMember, to role: BusinessRole) async {
        guard !isWorking, role != member.role else { return }
        await work {
            try await self.team.changeRole(businessId: self.business.id, managerRole: self.business.role,
                                           member: member, to: role)
        }
    }

    func remove(_ member: BusinessMember) async {
        guard !isWorking else { return }
        await work {
            try await self.team.remove(businessId: self.business.id, managerRole: self.business.role, member: member)
        }
    }

    private func work(_ action: () async throws -> Void) async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            errorMessage = nil
            members = (try? await team.members(businessId: business.id)) ?? members
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    private func loadNames() async {
        let persisted = (try? await contactUseCases.getPersistedContacts.execute())?.waanguContacts ?? []
        var names: [String: String] = [:]
        for contact in persisted where !contact.userId.isEmpty {
            names[contact.userId] = contact.name.isEmpty ? contact.phone : contact.name
        }
        memberNames = names
    }

    /// Reads what the invite form offers: the contacts that can be invited, and the places
    /// the invitation can be limited to. A failed read leaves the form usable with what it has.
    func loadInviteOptions() async {
        let persisted = (try? await contactUseCases.getPersistedContacts.execute())?.waanguContacts ?? []
        contacts = persisted.filter { $0.isWaanguUser && !$0.userId.isEmpty && !$0.isBlocked }
        locations = (try? await spaces.locations(businessId: business.id)) ?? []
    }

    /// - Returns: `true` when the invitation was sent.
    func invite(contact: WaanguContact, role: BusinessRole, locationId: String?) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        defer { isWorking = false }
        do {
            try await team.invite(businessId: business.id, inviterRole: business.role, userId: contact.userId,
                                  role: role, locationId: locationId)
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return false
        }
    }

    func cancel(_ invitation: BusinessInvitation) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await team.cancelInvitation(businessId: business.id, invitationId: invitation.id)
            invitations.removeAll { $0.id == invitation.id }
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
