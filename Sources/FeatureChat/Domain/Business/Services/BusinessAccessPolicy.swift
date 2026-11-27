//
//  BusinessAccessPolicy.swift
//  FeatureChat
//
//  Who sees the Business layer. One place decides; every entry point asks it.
//  Rules given by the backend (11 Nov 2026): the merchant layer is for a `WAANGU_MERCHANT`
//  account or a member of a business; only a `WAANGU_MERCHANT` account creates a business; there
//  is no separate override field. The server still has the last word: every Business screen also
//  handles a 403.
//

import Foundation

public enum BusinessAccessPolicy {

    /// The part of `typeUser` that names a business account. Login and contacts give
    /// `WAANGU_MERCHANT`; the other values are `WAANGU_USER`, `WAANGU_AGENT`, `WAANGU_ADMIN`...
    static let merchantMarker = "MERCHANT"

    #if DEBUG
    /// TEMPORARY, FOR TESTING ONLY — remove with the `if debugMerchantBypass` line below.
    /// While true, every account (and every contact) counts as a `WAANGU_MERCHANT` on this device, so
    /// the merchant screens can be reached with a regular user. It changes **only what the app shows**:
    /// the server still decides, and answers 403 to an account that is not a merchant or a member.
    /// Compiled out of release builds (`#if DEBUG`), so it cannot reach production.
    nonisolated(unsafe) public static var debugMerchantBypass = false
    #endif

    /// `true` for a business account: `typeUser` is `WAANGU_MERCHANT`, or contains `MERCHANT`,
    /// ignoring case. A missing value is a regular user.
    public static func isMerchant(_ typeUser: String?) -> Bool {
        #if DEBUG
        if debugMerchantBypass { return true }
        #endif
        guard let typeUser else { return false }
        return typeUser.range(of: merchantMarker, options: .caseInsensitive) != nil
    }

    /// What is known about the signed-in account.
    public struct Account: Equatable, Sendable {
        /// `typeUser` from chat login. Nil until the backend sends it: a regular user.
        public var typeUser: String?
        /// The account belongs to at least one business.
        public var isBusinessMember: Bool

        public init(typeUser: String? = nil, isBusinessMember: Bool = false) {
            self.typeUser = typeUser
            self.isBusinessMember = isBusinessMember
        }
    }

    /// "My businesses" and Business tools: a Merchant account, or a member of a business
    /// (an invited admin, staff or catalog manager of any account type). Hidden for everyone
    /// when the host turned the `business` module off.
    public static func canManageBusinesses(_ account: Account, hostModules: Set<ChatModule>) -> Bool {
        guard hostModules.contains(.business) else { return false }
        return isMerchant(account.typeUser) || account.isBusinessMember
    }

    /// Creating a business: a `WAANGU_MERCHANT` account only (the server answers 403 to any other).
    /// Membership is not enough: a member who is not a merchant can work in a business, not create one.
    public static func canCreateBusiness(_ account: Account, hostModules: Set<ChatModule>) -> Bool {
        guard hostModules.contains(.business) else { return false }
        return isMerchant(account.typeUser)
    }

    /// The buyer layer (storefront, catalog, cart) in a conversation: the other contact is a
    /// Merchant, or the conversation was opened from a storefront
    /// (`GET …/commerce/businesses` is not empty). A chat between two regular users shows nothing.
    public static func canShowBuyerLayer(
        contactTypeUser: String?,
        conversationHasBusinesses: Bool = false,
        hostModules: Set<ChatModule>
    ) -> Bool {
        guard hostModules.contains(.business) else { return false }
        return isMerchant(contactTypeUser) || conversationHasBusinesses
    }

    /// Invitations received: open to any account. That is how a regular user joins a
    /// business team; accepting one then unlocks the merchant layer through membership.
    public static func canSeeReceivedInvitations(hostModules: Set<ChatModule>) -> Bool {
        hostModules.contains(.business)
    }
}

extension WaanguContact {

    /// This contact is a business account (`typeUser` is `WAANGU_MERCHANT`).
    var isMerchantAccount: Bool { BusinessAccessPolicy.isMerchant(typeUser) }
}
