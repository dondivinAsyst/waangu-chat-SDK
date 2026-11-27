//
//  BusinessIdentityRequests.swift
//  FeatureChat
//
//  Request bodies of the Identity Business routes —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2, §3, §8.2, §8.3, §8.10.
//  Only the fields the contract shows. Nil optionals are left out of the body.
//

import Foundation

// MARK: - Business profile

/// `POST /businesses`. The creator becomes `OWNER`. `category` must be an active catalog code.
public struct CreateBusinessRequest: Encodable, Sendable {
    public let displayName: String
    public let countryCode: String
    public let legalName: String?
    public let description: String?
    public let category: String?
    public let phone: String?
    public let email: String?
    public let logoUrl: String?
    public let coverUrl: String?
    public let websiteUrl: String?
    public let instagramUrl: String?

    public init(displayName: String, countryCode: String, legalName: String? = nil,
                description: String? = nil, category: String? = nil, phone: String? = nil,
                email: String? = nil, logoUrl: String? = nil, coverUrl: String? = nil,
                websiteUrl: String? = nil, instagramUrl: String? = nil) {
        self.displayName = displayName
        self.countryCode = countryCode
        self.legalName = legalName
        self.description = description
        self.category = category
        self.phone = phone
        self.email = email
        self.logoUrl = logoUrl
        self.coverUrl = coverUrl
        self.websiteUrl = websiteUrl
        self.instagramUrl = instagramUrl
    }
}

/// `PATCH B`. "Profile mutations reuse the field names of the creation" (§8.2):
/// only the fields set are sent.
public struct UpdateBusinessRequest: Encodable, Sendable {
    public let displayName: String?
    public let legalName: String?
    public let description: String?
    public let category: String?
    public let phone: String?
    public let email: String?
    public let logoUrl: String?
    public let coverUrl: String?
    public let websiteUrl: String?
    public let instagramUrl: String?

    public init(displayName: String? = nil, legalName: String? = nil, description: String? = nil,
                category: String? = nil, phone: String? = nil, email: String? = nil,
                logoUrl: String? = nil, coverUrl: String? = nil, websiteUrl: String? = nil,
                instagramUrl: String? = nil) {
        self.displayName = displayName
        self.legalName = legalName
        self.description = description
        self.category = category
        self.phone = phone
        self.email = email
        self.logoUrl = logoUrl
        self.coverUrl = coverUrl
        self.websiteUrl = websiteUrl
        self.instagramUrl = instagramUrl
    }
}

/// `PUT B/status`. Owner only.
public struct BusinessStatusRequest: Encodable, Sendable {
    public let paused: Bool
    public init(paused: Bool) { self.paused = paused }
}

// MARK: - Locations and hours

/// `POST B/locations`.
public struct CreateBusinessLocationRequest: Encodable, Sendable {
    public let name: String
    public let countryCode: String
    public let addressLine1: String?
    public let city: String?
    public let postalCode: String?
    public let timezone: String?
    public let isActive: Bool?

    public init(name: String, countryCode: String, addressLine1: String? = nil, city: String? = nil,
                postalCode: String? = nil, timezone: String? = nil, isActive: Bool? = nil) {
        self.name = name
        self.countryCode = countryCode
        self.addressLine1 = addressLine1
        self.city = city
        self.postalCode = postalCode
        self.timezone = timezone
        self.isActive = isActive
    }
}

/// `PATCH B/locations/{locationId}`: name, country, address and active state (§2).
public struct UpdateBusinessLocationRequest: Encodable, Sendable {
    public let name: String?
    public let countryCode: String?
    public let addressLine1: String?
    public let city: String?
    public let postalCode: String?
    public let timezone: String?
    public let isActive: Bool?

    public init(name: String? = nil, countryCode: String? = nil, addressLine1: String? = nil,
                city: String? = nil, postalCode: String? = nil, timezone: String? = nil,
                isActive: Bool? = nil) {
        self.name = name
        self.countryCode = countryCode
        self.addressLine1 = addressLine1
        self.city = city
        self.postalCode = postalCode
        self.timezone = timezone
        self.isActive = isActive
    }
}

/// One weekly slot. Monday is `1`, Sunday `7`; `closesAt` is exclusive. A slot
/// crossing midnight is split in two (§2).
public struct OpeningIntervalDTO: Codable, Equatable, Sendable {
    public let day: Int
    public let opensAt: String
    public let closesAt: String

    public init(day: Int, opensAt: String, closesAt: String) {
        self.day = day
        self.opensAt = opensAt
        self.closesAt = closesAt
    }
}

/// `PUT B/locations/{locationId}/hours`. IANA timezone.
public struct OpeningHoursRequest: Encodable, Sendable {
    public let timezone: String
    public let intervals: [OpeningIntervalDTO]

    public init(timezone: String, intervals: [OpeningIntervalDTO]) {
        self.timezone = timezone
        self.intervals = intervals
    }
}

// MARK: - Team

/// `PATCH B/members/{memberId}`: `{"role":"STAFF"}`.
public struct UpdateBusinessMemberRoleRequest: Encodable, Sendable {
    public let role: String
    public init(role: String) { self.role = role }
}

/// `POST B/invitations`. The contract sends `locationId: null` for a
/// business-wide invitation, so null is written out rather than omitted.
public struct CreateBusinessInvitationRequest: Encodable, Sendable {
    public let userId: String
    public let role: String
    public let locationId: String?

    public init(userId: String, role: String, locationId: String?) {
        self.userId = userId
        self.role = role
        self.locationId = locationId
    }

    private enum CodingKeys: String, CodingKey { case userId, role, locationId }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(userId, forKey: .userId)
        try container.encode(role, forKey: .role)
        try container.encode(locationId, forKey: .locationId)
    }
}

// MARK: - Storefront and directory

/// `PUT B/storefront`.
public struct StorefrontVisibilityRequest: Encodable, Sendable {
    public let published: Bool
    public init(published: Bool) { self.published = published }
}

/// `PUT B/directory`.
public struct DirectoryListingRequest: Encodable, Sendable {
    public let listed: Bool
    public init(listed: Bool) { self.listed = listed }
}
