//
//  ReceivedInvitationsViewModel.swift
//  FeatureChat
//
//  The invitations this user received: accept or decline each.
//

import Foundation

@MainActor
final class ReceivedInvitationsViewModel: ObservableObject {

    @Published private(set) var invitations: [BusinessInvitation] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isWorking = false
    @Published private(set) var notice: String?
    @Published var errorMessage: String?

    private let team: any BusinessTeamUseCasesProtocol

    init(team: any BusinessTeamUseCasesProtocol) {
        self.team = team
    }

    var isEmpty: Bool { invitations.isEmpty && !isLoading && errorMessage == nil }

    func load() async {
        isLoading = invitations.isEmpty
        defer { isLoading = false }
        do {
            invitations = try await team.pendingInvitations()
            errorMessage = nil
        } catch {
            if invitations.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }

    func accept(_ invitation: BusinessInvitation) async {
        await decide(invitation, notice: BusinessStrings.accepted) { try await self.team.accept(invitation) }
    }

    func decline(_ invitation: BusinessInvitation) async {
        await decide(invitation, notice: BusinessStrings.declined) { try await self.team.decline(invitation) }
    }

    func dismissError() { errorMessage = nil }
    func dismissNotice() { notice = nil }

    private func decide(_ invitation: BusinessInvitation, notice: String,
                        _ action: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            invitations.removeAll { $0.id == invitation.id }
            self.notice = notice
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }
}
