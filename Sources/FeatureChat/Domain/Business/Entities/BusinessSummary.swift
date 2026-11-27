//
//  BusinessSummary.swift
//  FeatureChat
//
//  A business as a list row shows it — "Mes espaces", directory results.
//

import Foundation

public struct BusinessSummary: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let displayName: String
    public let countryCode: String?
    /// The category `code` (stable). The label is looked up in the catalog, never stored here.
    public let category: String?
    public let description: String?
    public let logoURL: String?
    /// Shown only when Identity returned it as `true`.
    public let isVerified: Bool
    /// The current user's role. Present on "my businesses" rows, nil on directory rows.
    public let role: BusinessRole?

    public init(id: String, displayName: String, countryCode: String? = nil, category: String? = nil,
                description: String? = nil, logoURL: String? = nil, isVerified: Bool = false,
                role: BusinessRole? = nil) {
        self.id = id
        self.displayName = displayName
        self.countryCode = countryCode
        self.category = category
        self.description = description
        self.logoURL = logoURL
        self.isVerified = isVerified
        self.role = role
    }
}
