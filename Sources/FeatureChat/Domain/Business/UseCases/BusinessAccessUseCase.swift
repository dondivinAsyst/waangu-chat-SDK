//
//  BusinessAccessUseCase.swift
//  FeatureChat
//
//  Builds the `BusinessAccessPolicy.Account` of the signed-in user.
//

import Foundation

protocol BusinessAccessUseCaseProtocol: Sendable {

    /// What is known about the account right now.
    ///
    /// Membership is read once and kept, so every entry point can ask without a
    /// request each time. `refresh: true` reads it again — after login, a contacts
    /// sync, accepting an invitation or creating a business (task 2.7).
    func account(refresh: Bool) async -> BusinessAccessPolicy.Account

    /// Forget the kept membership: the next `account` reads it again.
    func invalidate() async
}

actor BusinessAccessUseCase: BusinessAccessUseCaseProtocol {

    private let repository: any BusinessRepositoryProtocol
    private let typeUser: @Sendable () -> String?
    private let userId: @Sendable () -> String

    /// The membership read, and the user it was read for. `nil` means "not read yet",
    /// which is not the same as "read and not a member". A different user logging in
    /// finds a membership that is not theirs and reads it again.
    private var cachedMembership: (userId: String, isMember: Bool)?

    init(
        repository: any BusinessRepositoryProtocol,
        typeUser: @escaping @Sendable () -> String? = { CurrentSessionInfo.shared.typeUser },
        userId: @escaping @Sendable () -> String = { CurrentSessionInfo.shared.userId }
    ) {
        self.repository = repository
        self.typeUser = typeUser
        self.userId = userId
    }

    func account(refresh: Bool) async -> BusinessAccessPolicy.Account {
        if refresh { cachedMembership = nil }
        let isMember = await membership()
        return BusinessAccessPolicy.Account(
            typeUser: typeUser(),
            isBusinessMember: isMember
        )
    }

    func invalidate() {
        cachedMembership = nil
    }

    private func membership() async -> Bool {
        let currentUser = userId()
        if let cachedMembership, cachedMembership.userId == currentUser { return cachedMembership.isMember }
        do {
            let page = try await repository.myBusinesses(limit: 1, offset: 0)
            let isMember = !page.items.isEmpty
            cachedMembership = (currentUser, isMember)
            return isMember
        } catch {
            // A failed read hides nothing the user already had and is not kept:
            // the next ask tries again.
            return false
        }
    }
}
