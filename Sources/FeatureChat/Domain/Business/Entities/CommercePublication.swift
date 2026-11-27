//
//  CommercePublication.swift
//  FeatureChat
//
//  Commerce providers and the publication review — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3, §8.6.
//

import Foundation

/// A catalog provider the deployment offers. `code` is `ECOMMERCE_LITE` or `PARTNER_CATALOG`.
public struct CommerceProvider: Identifiable, Equatable, Hashable, Sendable {
    public let code: String
    /// A name to show, when the server gave one.
    public let displayName: String?
    /// What the provider implements, as the server names it (`catalogRead`, `catalogReview`,
    /// `priceRead`, `stockRead`, `checkout`).
    public let capabilities: [String]
    /// `false` for a provider known only by its code (the one Core returned with a shared message):
    /// what it implements has not been read, which is not the same as "implements nothing".
    public let capabilitiesKnown: Bool
    /// Why something is off. Shown as the server wrote it.
    public let blockers: [String]

    public var id: String { code }

    /// - Parameter capabilities: nil when they were not read.
    public init(code: String, displayName: String? = nil, capabilities: [String]? = nil, blockers: [String] = []) {
        self.code = code
        self.displayName = displayName
        self.capabilities = capabilities ?? []
        self.capabilitiesKnown = capabilities != nil
        self.blockers = blockers
    }

    /// Whether the provider implements `capability`. When they were not read, `true`: the feature
    /// is not hidden on a guess, and the server still refuses what it does not offer.
    public func supports(_ capability: String) -> Bool {
        guard capabilitiesKnown else { return true }
        return capabilities.contains { $0.caseInsensitiveCompare(capability) == .orderedSame }
    }
}

/// One product of the publication review: visible in the Waangu storefront or hidden.
public struct CommercePublication: Identifiable, Equatable, Hashable, Sendable {
    /// `publicationRef`: what the show / hide call takes.
    public let publicationRef: String
    public let productRef: String?
    public let title: String
    public let isVisible: Bool

    public var id: String { publicationRef }

    public init(publicationRef: String, productRef: String? = nil, title: String, isVisible: Bool) {
        self.publicationRef = publicationRef
        self.productRef = productRef
        self.title = title
        self.isVisible = isVisible
    }
}
