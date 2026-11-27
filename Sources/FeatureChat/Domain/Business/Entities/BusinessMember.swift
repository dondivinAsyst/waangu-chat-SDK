//
//  BusinessMember.swift
//  FeatureChat
//
//  A member of a business team — backend answer B1 (11 Nov).
//

import Foundation

public struct BusinessMember: Identifiable, Equatable, Hashable, Sendable {
    /// The `memberId` that changing a role and removing a member take.
    public let id: String
    public let userId: String
    public let role: BusinessRole
    /// `nil` means the whole business.
    public let locationId: String?
    public let createdAt: String?

    public init(id: String, userId: String, role: BusinessRole, locationId: String? = nil, createdAt: String? = nil) {
        self.id = id
        self.userId = userId
        self.role = role
        self.locationId = locationId
        self.createdAt = createdAt
    }
}

public extension BusinessRole {

    /// Whether this role may change the role of, or remove, a member who holds `target`.
    /// The `OWNER` manages everyone but the owner; an `ADMIN` manages only the roles below it (the
    /// contract says only the owner manages an admin). Others manage nobody.
    func canManageMember(holding target: BusinessRole) -> Bool {
        switch self {
        case .owner: return target != .owner
        case .admin: return target != .owner && target != .admin
        default:     return false
        }
    }
}
