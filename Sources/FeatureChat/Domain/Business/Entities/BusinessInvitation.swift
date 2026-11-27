//
//  BusinessInvitation.swift
//  FeatureChat
//
//  An invitation to join a business team — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2, §8.3.
//

import Foundation

public struct BusinessInvitation: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let businessId: String
    public let businessName: String
    public let role: BusinessRole
    public let locationId: String?
    public let locationName: String?
    /// The user invited (set on invitations a business sent).
    public let recipientId: String?
    /// e.g. `PENDING`. Kept as the server wrote it.
    public let status: String
    public let createdAt: String?
    public let expiresAt: String?

    public init(id: String, businessId: String, businessName: String, role: BusinessRole,
                locationId: String? = nil, locationName: String? = nil, recipientId: String? = nil,
                status: String, createdAt: String? = nil, expiresAt: String? = nil) {
        self.id = id
        self.businessId = businessId
        self.businessName = businessName
        self.role = role
        self.locationId = locationId
        self.locationName = locationName
        self.recipientId = recipientId
        self.status = status
        self.createdAt = createdAt
        self.expiresAt = expiresAt
    }

    /// Only a pending invitation can be accepted, declined or cancelled.
    public var isPending: Bool { status.uppercased() == "PENDING" }
}

public extension BusinessRole {
    /// The roles an inviter may attribute. `OWNER` is never offered (the creator is the owner), and
    /// only the `OWNER` may invite or manage an `ADMIN` (backend, 11 Nov). Anyone else invites nobody.
    static func invitable(by inviter: BusinessRole?) -> [BusinessRole] {
        switch inviter {
        case .owner?: return [.admin, .staff]
        case .admin?: return [.staff]
        default:      return []
        }
    }
}
