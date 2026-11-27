//
//  BusinessToolsViewModel.swift
//  FeatureChat
//
//  The Business tools hub of one business: what the role can do, and pausing.
//

import Foundation

@MainActor
final class BusinessToolsViewModel: ObservableObject {

    let business: BusinessSummary

    /// The management profile, read so the hub shows the real state (paused, suspended).
    @Published private(set) var profile: BusinessProfile?
    @Published private(set) var isWorking = false
    /// Said after a successful pause or resume.
    @Published private(set) var notice: String?
    @Published var errorMessage: String?

    /// Discussions of the team inbox already on this device; `nil` until read or without access.
    @Published private(set) var inboxDiscussionCount: Int?

    private let useCases: any BusinessSpacesUseCasesProtocol
    private let inbox: (any BusinessInboxUseCasesProtocol)?

    init(business: BusinessSummary, useCases: any BusinessSpacesUseCasesProtocol,
         inbox: (any BusinessInboxUseCasesProtocol)? = nil) {
        self.business = business
        self.useCases = useCases
        self.inbox = inbox
    }

    /// Whether this member may pause or resume. A missing role (not read) allows nothing.
    var canPause: Bool { business.role?.allows(.pauseBusiness) ?? false }

    /// `nil` until the profile was read: the state is then unknown.
    var isPaused: Bool? { profile?.isPaused }
    var isSuspended: Bool { profile?.isSuspended ?? false }

    /// Pause is offered unless the business is known to be paused already; resume only when it is
    /// known to be. Unknown state (the read failed) offers both, as before.
    var offersPause: Bool { isPaused != true && !isSuspended }
    var offersResume: Bool { isPaused != false && !isSuspended }

    /// Reads the business profile. It is readable by any member, also during a pause. A failure
    /// leaves the state unknown, never "active".
    func load() async {
        profile = try? await useCases.profile(businessId: business.id)
        // The local copy only: the inbox screen itself asks the server.
        if showsTeamInbox, let inbox {
            inboxDiscussionCount = await inbox.cachedDiscussions(business: business).count
        }
    }

    /// Any member sees the team (a member limited to a place sees only their own row); the invitations
    /// inside it are for `OWNER` and `ADMIN`.
    var showsTeam: Bool { business.role != nil }

    /// Whether this member may publish the storefront and list it in the directory.
    var canPublishStorefront: Bool { business.role?.allows(.publishStorefront) ?? false }

    /// Whether this member may read the commerce statistics.
    var canViewStatistics: Bool { business.role?.allows(.viewCommerceStatistics) ?? false }

    /// The team inbox: `OWNER`, `ADMIN` and `STAFF`, and not while the business is paused or suspended.
    var showsTeamInbox: Bool {
        (business.role?.allows(.useTeamInbox) ?? false) && profile?.isPaused != true && !isSuspended
    }

    /// Whether this member may read the Commerce connection status (`OWNER` and `ADMIN`).
    var canViewConnection: Bool { business.role?.allows(.viewConnectionStatus) ?? false }

    /// Whether this member may review, show or hide publications.
    var canReviewPublications: Bool { business.role?.allows(.reviewPublications) ?? false }

    func setPaused(_ paused: Bool) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await useCases.setPaused(businessId: business.id, paused: paused)
            notice = paused ? BusinessStrings.paused : BusinessStrings.resumed
            errorMessage = nil
            // What the server now holds: read it again rather than assume.
            await load()
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
    func dismissNotice() { notice = nil }
}
