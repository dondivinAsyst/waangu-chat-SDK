//
//  BusinessProfile.swift
//  FeatureChat
//
//  A business, its places and its opening hours — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2.
//

import Foundation

/// The management profile of a business (`GET B`).
public struct BusinessProfile: Identifiable, Equatable, Sendable {
    public let id: String
    public let displayName: String
    public let legalName: String?
    public let countryCode: String?
    /// The category `code`. Show the catalog's `name`, keep the code.
    public let category: String?
    public let description: String?
    public let phone: String?
    public let email: String?
    public let logoURL: String?
    public let coverURL: String?
    public let websiteURL: String?
    public let instagramURL: String?
    public let isVerified: Bool
    /// The owner paused the business. Nil when the server did not say (a storefront read).
    public let isPaused: Bool?
    public let storefrontPublished: Bool?
    public let directoryListed: Bool?
    /// The business `status` as the server wrote it: `ACTIVE`, or suspended by the platform.
    public let platformStatus: String?

    /// Suspended by the platform: nothing the owner does changes it.
    public var isSuspended: Bool {
        guard let status = platformStatus, !status.isEmpty else { return false }
        return status.caseInsensitiveCompare("ACTIVE") != .orderedSame
    }

    public init(id: String, displayName: String, legalName: String? = nil, countryCode: String? = nil,
                category: String? = nil, description: String? = nil, phone: String? = nil,
                email: String? = nil, logoURL: String? = nil, coverURL: String? = nil,
                websiteURL: String? = nil, instagramURL: String? = nil, isVerified: Bool = false,
                isPaused: Bool? = nil, storefrontPublished: Bool? = nil, directoryListed: Bool? = nil,
                platformStatus: String? = nil) {
        self.id = id
        self.displayName = displayName
        self.legalName = legalName
        self.countryCode = countryCode
        self.category = category
        self.description = description
        self.phone = phone
        self.email = email
        self.logoURL = logoURL
        self.coverURL = coverURL
        self.websiteURL = websiteURL
        self.instagramURL = instagramURL
        self.isVerified = isVerified
        self.isPaused = isPaused
        self.storefrontPublished = storefrontPublished
        self.directoryListed = directoryListed
        self.platformStatus = platformStatus
    }
}

/// One entry of the category catalog. Read at the time a form opens, never hard-coded.
public struct BusinessCategory: Identifiable, Equatable, Hashable, Sendable {
    /// Stable and unique; what the profile stores.
    public let code: String
    /// The label to show.
    public let name: String
    public let isActive: Bool

    public var id: String { code }

    public init(code: String, name: String, isActive: Bool = true) {
        self.code = code
        self.name = name
        self.isActive = isActive
    }
}

/// An establishment of a business.
public struct BusinessLocation: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let countryCode: String?
    public let addressLine1: String?
    public let city: String?
    public let postalCode: String?
    public let timezone: String?
    public let isActive: Bool
    public let hours: OpeningHours?

    public init(id: String, name: String, countryCode: String? = nil, addressLine1: String? = nil,
                city: String? = nil, postalCode: String? = nil, timezone: String? = nil,
                isActive: Bool = true, hours: OpeningHours? = nil) {
        self.id = id
        self.name = name
        self.countryCode = countryCode
        self.addressLine1 = addressLine1
        self.city = city
        self.postalCode = postalCode
        self.timezone = timezone
        self.isActive = isActive
        self.hours = hours
    }

    /// One line: the address as far as it is known.
    public var addressLine: String {
        [addressLine1, postalCode, city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// One weekly slot. Monday is `1`, Sunday `7`. `closesAt` is exclusive, and a slot
/// that crosses midnight is split in two. Times are `HH:mm`.
public struct OpeningInterval: Equatable, Hashable, Sendable {
    public let day: Int
    public let opensAt: String
    public let closesAt: String

    public init(day: Int, opensAt: String, closesAt: String) {
        self.day = day
        self.opensAt = opensAt
        self.closesAt = closesAt
    }
}

/// Opening hours as read: show `status`, `intervals` and `checkedAt`.
public struct OpeningHours: Equatable, Hashable, Sendable {
    /// IANA timezone, e.g. `Africa/Bujumbura`.
    public let timezone: String
    public let intervals: [OpeningInterval]
    /// What the server says about now, e.g. `OPEN`. Not interpreted here.
    public let status: String?
    public let checkedAt: String?

    public init(timezone: String, intervals: [OpeningInterval], status: String? = nil, checkedAt: String? = nil) {
        self.timezone = timezone
        self.intervals = intervals
        self.status = status
        self.checkedAt = checkedAt
    }
}

// MARK: - Drafts

/// What the "new business" form collects. Optional fields left empty are not sent.
public struct NewBusinessDraft: Equatable, Sendable {
    public var displayName: String
    public var countryCode: String
    public var legalName: String?
    public var category: String?
    public var description: String?
    public var phone: String?
    public var email: String?
    public var websiteURL: String?
    public var instagramURL: String?
    /// URLs of images already uploaded (the route takes links, not files).
    public var logoURL: String?
    public var coverURL: String?

    public init(displayName: String = "", countryCode: String = "", legalName: String? = nil,
                category: String? = nil, description: String? = nil, phone: String? = nil,
                email: String? = nil, websiteURL: String? = nil, instagramURL: String? = nil,
                logoURL: String? = nil, coverURL: String? = nil) {
        self.displayName = displayName
        self.countryCode = countryCode
        self.legalName = legalName
        self.category = category
        self.description = description
        self.phone = phone
        self.email = email
        self.websiteURL = websiteURL
        self.instagramURL = instagramURL
        self.logoURL = logoURL
        self.coverURL = coverURL
    }
}

/// The fields of a profile edit. Only what is set is sent.
public struct BusinessProfileChanges: Equatable, Sendable {
    /// The design lets the name be edited; the contract does not list it among the editable
    /// fields, so the server may refuse it (shown as its error).
    public var displayName: String?
    public var category: String?
    public var description: String?
    public var phone: String?
    public var email: String?
    public var websiteURL: String?
    public var instagramURL: String?
    /// URLs of images already uploaded (the route takes links, not files).
    public var logoURL: String?
    public var coverURL: String?

    public init(displayName: String? = nil, category: String? = nil, description: String? = nil,
                phone: String? = nil, email: String? = nil, websiteURL: String? = nil,
                instagramURL: String? = nil, logoURL: String? = nil, coverURL: String? = nil) {
        self.displayName = displayName
        self.category = category
        self.description = description
        self.phone = phone
        self.email = email
        self.websiteURL = websiteURL
        self.instagramURL = instagramURL
        self.logoURL = logoURL
        self.coverURL = coverURL
    }
}

/// What the location form collects, for a new place and for an edit.
public struct LocationDraft: Equatable, Sendable {
    public var name: String
    public var countryCode: String
    public var addressLine1: String?
    public var city: String?
    public var postalCode: String?
    public var timezone: String?
    public var isActive: Bool

    public init(name: String = "", countryCode: String = "", addressLine1: String? = nil, city: String? = nil,
                postalCode: String? = nil, timezone: String? = nil, isActive: Bool = true) {
        self.name = name
        self.countryCode = countryCode
        self.addressLine1 = addressLine1
        self.city = city
        self.postalCode = postalCode
        self.timezone = timezone
        self.isActive = isActive
    }

    public init(_ location: BusinessLocation) {
        self.init(name: location.name, countryCode: location.countryCode ?? "",
                  addressLine1: location.addressLine1, city: location.city,
                  postalCode: location.postalCode, timezone: location.timezone, isActive: location.isActive)
    }
}
