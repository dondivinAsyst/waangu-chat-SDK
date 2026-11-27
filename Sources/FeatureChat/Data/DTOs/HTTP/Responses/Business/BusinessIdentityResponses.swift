//
//  BusinessIdentityResponses.swift
//  FeatureChat
//
//  Response bodies of the Identity Business routes —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §1, §2, §3, §8.2–§8.4, §8.10.
//  Fields are optional where the contract does not promise them, so a lighter
//  response (directory item, list row) decodes into the same type.
//  Dates stay ISO-8601 text: the shared decoder expects numeric dates.
//

import Foundation

// MARK: - Envelope

/// `data` of an Identity Business response (§1): read `result`, after checking
/// `contractVersion == 1` and that `tenantId` / `actorUserId` match the session.
///
/// Wrapped in `IdentityAPIResponse`. Not used by `GET /businesses/categories`,
/// which puts its list directly in `data`.
public struct BusinessIdentityDataDTO<Result: Decodable>: Decodable {
    public let contractVersion: Int?
    public let tenantId: String?
    public let actorUserId: String?
    public let result: Result?
}

/// Identity Business paging: `{ items, pagination: { limit, offset, hasMore } }`.
public struct BusinessOffsetPageDTO<Item: Decodable>: Decodable {
    public let items: [Item]?
    public let pagination: BusinessOffsetPaginationDTO?
}

public struct BusinessOffsetPaginationDTO: Decodable {
    public let limit: Int?
    public let offset: Int?
    public let hasMore: Bool?
}

// MARK: - Catalog of categories

/// `GET /businesses/categories`: the active categories.
public struct BusinessCategoryDTO: Decodable {
    public let code: String
    public let name: String?
    public let active: Bool?
}

// MARK: - Business

/// A business as Identity shows it: management profile (`GET B`), storefront
/// (`GET B/storefront`), directory row and "my businesses" row.
///
/// The storefront excludes `legalName` and management data (§8.2). `verified`
/// is displayed only when it is `true`.
public struct BusinessProfileDTO: Decodable {
    public let id: String
    public let displayName: String?
    public let legalName: String?
    public let countryCode: String?
    public let description: String?
    public let category: String?
    public let phone: String?
    public let email: String?
    public let logoUrl: String?
    public let coverUrl: String?
    public let websiteUrl: String?
    public let instagramUrl: String?
    public let verified: Bool?
    /// Management profile (`GET B`, readable by any member during a pause): the state of the three
    /// switches, and the business `status` (`ACTIVE`, or suspended by the platform).
    public let ownerPaused: Bool?
    public let storefrontPublished: Bool?
    public let directoryListed: Bool?
    public let status: String?
    /// Present on "my businesses" rows (§2).
    public let membershipRole: String?
    /// Present on the storefront (§8.2).
    public let locations: BusinessOffsetPageDTO<BusinessLocationDTO>?
}

/// One member of a business team (`GET B/members`, backend B1). `id` is the `memberId` that
/// `PATCH` and `DELETE B/members/{memberId}` take. There is **no display name**.
public struct BusinessMemberDTO: Decodable {
    public let id: String
    public let userId: String?
    public let role: String?
    /// `null` means the whole business.
    public let locationId: String?
    public let businessId: String?
    public let tenantId: String?
    public let createdAt: String?
    public let updatedAt: String?
}

/// An establishment. `hours` is present on the storefront.
public struct BusinessLocationDTO: Decodable {
    public let id: String
    public let name: String?
    public let countryCode: String?
    public let addressLine1: String?
    public let city: String?
    public let postalCode: String?
    public let timezone: String?
    public let isActive: Bool?
    public let hours: OpeningHoursDTO?
}

/// Opening hours as read: use `status`, `intervals` and `checkedAt` (§2).
public struct OpeningHoursDTO: Decodable {
    public let timezone: String?
    public let intervals: [OpeningIntervalDTO]?
    public let status: String?
    public let checkedAt: String?
}

// MARK: - Invitations

/// One invitation (§8.3). `status` e.g. `PENDING`.
public struct BusinessInvitationDTO: Decodable {
    public let id: String
    public let tenantId: String?
    public let businessId: String?
    public let recipientId: String?
    public let invitedBy: String?
    public let role: String?
    public let locationId: String?
    public let createdAt: String?
    public let expiresAt: String?
    public let decidedAt: String?
    public let businessName: String?
    public let locationName: String?
    public let status: String?
}

// MARK: - Storefront, directory, contact link

/// `PUT B/storefront` result (§8.10).
public struct StorefrontVisibilityDTO: Decodable {
    public let businessId: String
    public let published: Bool
}

/// `PUT B/directory` result (§8.10).
public struct DirectoryListingDTO: Decodable {
    public let businessId: String
    public let listed: Bool
}

/// `GET B/contact-link` (§3).
public struct BusinessContactLinkDTO: Decodable {
    public let chatLink: String?
    public let whatsappLink: String?
    public let qrTarget: String?
    public let qrCodePng: String?
}
