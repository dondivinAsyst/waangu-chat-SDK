//
//  StorefrontProfile.swift
//  FeatureChat
//
//  What a buyer sees of a business — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3, §8.2.
//

import Foundation

/// The visible profile of a business and its places (`GET B/storefront`). It carries only
/// the publishable fields: no legal name, no management data.
public struct StorefrontProfile: Equatable, Sendable {
    public let business: BusinessProfile
    public let locations: [BusinessLocation]

    public init(business: BusinessProfile, locations: [BusinessLocation]) {
        self.business = business
        self.locations = locations
    }
}
