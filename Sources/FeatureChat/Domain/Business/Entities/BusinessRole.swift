//
//  BusinessRole.swift
//  FeatureChat
//
//  Business V3 — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2, "Rôles Business usuels".
//

import Foundation

/// The role a member holds in one business (`membershipRole`).
///
/// BUSINESS-19.1: owner, admin, staff. A role this client does not know (an older
/// `CATALOG_MANAGER` included) is kept as `.other`, never dropped: it shows no action, and the
/// server still has the last word on every call.
public enum BusinessRole: Equatable, Hashable, Sendable {
    case owner
    case admin
    case staff
    case other(String)

    public init(rawValue: String) {
        switch rawValue.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "OWNER":           self = .owner
        case "ADMIN":           self = .admin
        case "STAFF":           self = .staff
        default:                self = .other(rawValue)
        }
    }

    /// The text the server expects, e.g. in `{"role":"STAFF"}`.
    public var rawValue: String {
        switch self {
        case .owner:          return "OWNER"
        case .admin:          return "ADMIN"
        case .staff:          return "STAFF"
        case .other(let raw): return raw
        }
    }
}

/// What a screen offers, per the role table of the contract. Used to hide
/// actions; a refusal from the server (403) is still handled on every call.
public enum BusinessAction: Equatable, Hashable, Sendable {
    /// Publish the storefront (contract §2: with setting up the connection, which is not ours).
    case publishStorefront
    /// Read the management catalog and share it in a conversation.
    case readCatalogAndShare
    /// Review, show or hide a publication.
    case reviewPublications
    /// Decide on an order request (also needs access to the conversation and the location).
    case decideOrderRequests
    /// Pause or resume the business: the owner's action (§2).
    case pauseBusiness
    /// Read the commerce statistics: "établissement et rôle de gestion des demandes" (§6), so the
    /// same roles as deciding on a request.
    case viewCommerceStatistics
    /// Invite, see the invitations sent, cancel one (backend, 11 Nov): `OWNER` and `ADMIN`.
    case manageInvitations
    /// Read the Commerce connection status: `OWNER` and `ADMIN` only (backend B5).
    case viewConnectionStatus
    /// Read and answer the conversations of the merchant account for the business: `OWNER`, `ADMIN`
    /// and `STAFF` (contract §4bis). Also refused while the business is paused.
    case useTeamInbox
}

public extension BusinessRole {

    /// Whether this role usually allows `action` (contract §2). Unknown roles allow nothing.
    func allows(_ action: BusinessAction) -> Bool {
        switch action {
        case .publishStorefront:   return [.owner, .admin].contains(self)
        case .readCatalogAndShare: return [.owner, .admin, .staff].contains(self)
        case .reviewPublications:  return [.owner, .admin].contains(self)
        case .decideOrderRequests: return [.owner, .admin, .staff].contains(self)
        case .pauseBusiness:       return self == .owner
        case .viewCommerceStatistics: return [.owner, .admin, .staff].contains(self)
        case .manageInvitations:   return [.owner, .admin].contains(self)
        case .viewConnectionStatus: return [.owner, .admin].contains(self)
        case .useTeamInbox:        return [.owner, .admin, .staff].contains(self)
        }
    }
}
