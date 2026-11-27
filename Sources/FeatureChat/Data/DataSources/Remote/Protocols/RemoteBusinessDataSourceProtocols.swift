//
//  RemoteBusinessDataSourceProtocols.swift
//  FeatureChat
//
//  Raw access to the Business V3 routes — INTEGRATION-MOBILE-WEB-BUSINESS-3.md.
//  Return DTOs and throw `BusinessError`; turning DTOs into domain terms is the
//  repositories' job.
//
//  Only reads whose response the contract shows are here. Not yet, because the contract gives
//  no response shape: `GET B/members`, `GET B/authorization`, `GET /commerce/providers`,
//  `GET C`, `GET K/orders`, `GET K/merchant-orders`. Their endpoints exist.
//

import Foundation

/// Identity: businesses, locations, team, storefront, directory.
public protocol RemoteBusinessIdentityDataSourceProtocol: Sendable {

    // Spaces
    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPageDTO<BusinessProfileDTO>
    func categories() async throws -> [BusinessCategoryDTO]
    func createBusiness(_ request: CreateBusinessRequest) async throws
    func business(businessId: String) async throws -> BusinessProfileDTO
    func updateBusiness(businessId: String, _ request: UpdateBusinessRequest) async throws
    func setStatus(businessId: String, _ request: BusinessStatusRequest) async throws

    // Locations and hours
    func locations(businessId: String) async throws -> BusinessOffsetPageDTO<BusinessLocationDTO>
    func createLocation(businessId: String, _ request: CreateBusinessLocationRequest) async throws
    func location(businessId: String, locationId: String) async throws -> BusinessLocationDTO
    func updateLocation(businessId: String, locationId: String, _ request: UpdateBusinessLocationRequest) async throws
    func hours(businessId: String, locationId: String) async throws -> OpeningHoursDTO
    func setHours(businessId: String, locationId: String, _ request: OpeningHoursRequest) async throws

    // Team and invitations
    func members(businessId: String, limit: Int, offset: Int) async throws -> BusinessOffsetPageDTO<BusinessMemberDTO>
    func updateMember(businessId: String, memberId: String, _ request: UpdateBusinessMemberRoleRequest) async throws
    func removeMember(businessId: String, memberId: String) async throws
    func invite(businessId: String, _ request: CreateBusinessInvitationRequest) async throws
    func invitations(businessId: String) async throws -> BusinessOffsetPageDTO<BusinessInvitationDTO>
    func cancelInvitation(businessId: String, invitationId: String) async throws
    func myInvitations() async throws -> BusinessOffsetPageDTO<BusinessInvitationDTO>
    func acceptInvitation(invitationId: String) async throws
    func declineInvitation(invitationId: String) async throws

    // Storefront, directory, contact link
    func setStorefront(businessId: String, _ request: StorefrontVisibilityRequest) async throws -> StorefrontVisibilityDTO
    func setDirectory(businessId: String, _ request: DirectoryListingRequest) async throws -> DirectoryListingDTO
    func directory(query: String?, category: String?, limit: Int, offset: Int) async throws
        -> BusinessOffsetPageDTO<BusinessProfileDTO>
    func storefront(businessId: String, limit: Int?, offset: Int?) async throws -> BusinessProfileDTO
    func storefrontLocation(businessId: String, locationId: String) async throws -> BusinessLocationDTO
    func contactLink(businessId: String, target: String, text: String?) async throws -> BusinessContactLinkDTO

}

/// Integration: buyer catalog, offers, publication review.
public protocol RemoteCommerceIntegrationDataSourceProtocol: Sendable {

    func providers() async throws -> CommerceProvidersDTO
    func connection(businessId: String, provider: String) async throws -> CommerceConnectionDTO

    func storefrontProducts(businessId: String, provider: String, locationId: String,
                            limit: Int, cursor: String?, category: String?) async throws -> StorefrontProductsPageDTO
    func storefrontCategories(businessId: String, provider: String, locationId: String) async throws
        -> StorefrontCategoriesDTO
    func storefrontProduct(businessId: String, provider: String, productRef: String,
                           locationId: String) async throws -> StorefrontProductDTO
    func offers(businessId: String, provider: String, _ request: StorefrontOffersRequest) async throws
        -> StorefrontOffersDTO

    func publications(businessId: String, provider: String, locationId: String,
                      limit: Int, cursor: String?) async throws -> CommerceCursorPageDTO<PublicationDTO>
    func setPublication(businessId: String, provider: String, publicationRef: String,
                        _ request: PublicationVisibilityRequest) async throws -> PublicationDTO

}

/// Core: sharing, cart, order request, checkout, payment, tracking, commerce statistics.
public protocol RemoteConversationCommerceDataSourceProtocol: Sendable {

    func shareProduct(conversationId: String, _ request: ShareProductRequest) async throws
    func shareStorefront(conversationId: String, _ request: ShareStorefrontRequest) async throws
    func sharedProduct(conversationId: String, codeMessage: String) async throws -> SharedProductDTO

    func createCart(conversationId: String, _ request: CreateCartRequest) async throws -> OrderRequestDTO
    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequestDTO?
    func cart(conversationId: String, cartId: String) async throws -> OrderRequestDTO
    func updateCartItems(conversationId: String, cartId: String, _ request: UpdateCartItemsRequest) async throws
        -> OrderRequestDTO
    func submitCart(conversationId: String, cartId: String, _ request: ExpectedVersionRequest) async throws
        -> OrderRequestDTO
    func order(conversationId: String, requestId: String) async throws -> OrderRequestDTO
    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequestDTO
    func conversationBusinesses(conversationId: String) async throws -> ConversationBusinessesDTO
    func writeToBusiness(businessId: String) async throws -> BusinessConversationDTO
    /// A team member answers for the business; the response is not described, any is accepted.
    func replyAsBusiness(businessId: String, conversationId: String, _ request: BusinessReplyRequest) async throws
    /// Bare arrays, offset paging, no `hasMore` (backend A6).
    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequestDTO]
    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequestDTO]
    func decide(conversationId: String, requestId: String, _ request: MerchantDecisionRequest) async throws
        -> OrderRequestDTO

    func checkout(conversationId: String, requestId: String, _ request: CheckoutRequest) async throws -> CheckoutDTO
    func checkoutStatus(conversationId: String, requestId: String) async throws -> CheckoutDTO
    func payment(conversationId: String, requestId: String, _ request: PaymentMethodRequest) async throws
        -> PaymentIntentDTO
    func tracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO
    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO

    func commerceStatistics(businessId: String, locationId: String, from: String, to: String) async throws
        -> CommerceStatisticsDTO
}

/// Projection: the team inbox of a business (contract §4bis).
public protocol RemoteBusinessInboxDataSourceProtocol: Sendable {
    func syncConversations(businessId: String, since: Date?, limit: Int, cursor: String?) async throws
        -> ConversationSyncResponseDTO
    func syncMessages(businessId: String, conversationId: String, since: Date?, limit: Int) async throws
        -> MessageSyncResponseDTO
}
