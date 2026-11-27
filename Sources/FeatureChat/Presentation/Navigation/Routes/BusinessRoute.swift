//
//  BusinessRoute.swift
//  FeatureChat
//
//  Business screens, pushed inside the Settings stack (Settings → Mes entreprises).
//

import Foundation

/// Carries the business (and its role) the screen is about, so a screen never has to
/// read it again just to know what it is allowed to show. Later phases add their cases.
public enum BusinessRoute: Hashable, Sendable {
    case myBusinesses
    case tools(BusinessSummary)
    case profile(BusinessSummary)
    case locations(BusinessSummary)
    case hours(BusinessSummary, BusinessLocation)
    case team(BusinessSummary)
    case receivedInvitations
    case visibility(BusinessSummary)
    case contactLink(BusinessSummary)
    case publications(BusinessSummary)
    case statistics(BusinessSummary)
    case connection(BusinessSummary)
    /// The team inbox of a business and one of its conversations (contract §4bis).
    case teamInbox(BusinessSummary)
    case directory
    case storefront(BusinessSummary)
    case storefrontLocation(BusinessSummary, BusinessLocation)
    case catalog(BusinessSummary, BusinessLocation)
    /// A catalog opened from a shared message: the provider is the one Core returned with it.
    case sharedCatalog(BusinessSummary, BusinessLocation, providerCode: String)
    /// `receivedAt`: when the share message arrived, so a 404 right after it reads "try again later".
    case sharedCard(conversationId: String, codeMessage: String, receivedAt: Date? = nil)
    /// The buyer's cart / request of a shared message. `addProductRef` adds that product once it is open.
    case orderRequest(conversationId: String, sharedMessageId: String, storefront: SharedStorefrontRef, addProductRef: String?)
    case merchantOrder(conversationId: String, requestId: String)
    /// The buyer's order: checkout, payment and tracking of a confirmed request.
    case checkout(conversationId: String, request: OrderRequest)
    case merchantTracking(conversationId: String, requestId: String)
    /// Opened from a commerce line in the thread: the buyer's order or the merchant's request.
    case orderEvent(conversationId: String, orderRequestId: String)
    case product(BusinessSummary, BusinessLocation, CatalogProduct, providerCode: String)
    /// The requests of one conversation: the buyer's own, or those a place received.
    case requests(conversationId: String, scope: OrderRequestScope)
    /// The businesses of a conversation, opened from its header.
    case conversationBusinesses(conversationId: String)

    // MARK: Design v5 screens

    /// M3a · the verification badge request (BUSINESS-03).
    case verification(BusinessSummary)
    /// S1 · welcome and away messages, service hours and holidays (BUSINESS-08/09).
    case autoMessages(BusinessSummary)
    /// S2 · quick replies and tags (BUSINESS-07/06).
    case replies(BusinessSummary)
    /// S3 · customer files (BUSINESS-05).
    case customers(BusinessSummary)
    /// S4 · who answers on behalf of the business, and my devices (BUSINESS-19.2/19.3).
    case access(BusinessSummary)
    /// S5 · the business assistant (BUSINESS-20).
    case assistant(BusinessSummary)
    /// S6 · statuses and the business channel (BUSINESS-21).
    case posts(BusinessSummary)
    /// S7 · inbox views (BUSINESS-06.3).
    case inboxViews(BusinessSummary)
    /// S8 · share the storefront or a product in a conversation (BUSINESS-10.2/10.3).
    case share(BusinessSummary)
}

/// Whose requests a conversation's request list shows.
public enum OrderRequestScope: Hashable, Sendable {
    case mine
    case received(BusinessSummary, locationId: String)

    var isMine: Bool { if case .mine = self { return true }; return false }
}
