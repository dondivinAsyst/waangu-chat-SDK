//
//  ConversationCommerceEndpoints.swift
//  FeatureChat
//
//  Core routes of Business V3 — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §4–§6.
//  Prefix `/chat-core` in place of the contract's `/v1`, like `ChatFinanceEndpoints`.
//  `K = /conversations/{conversationId}/commerce`.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum ConversationCommerceEndpoints {

    // MARK: Sharing
    case shareProduct(conversationId: String, ShareProductRequest)
    case shareStorefront(conversationId: String, ShareStorefrontRequest)
    case sharedProduct(conversationId: String, codeMessage: String)

    // MARK: Cart and order request
    case createCart(conversationId: String, CreateCartRequest)
    case draftCart(conversationId: String, sharedMessageId: String)
    case cart(conversationId: String, cartId: String)
    case updateCartItems(conversationId: String, cartId: String, UpdateCartItemsRequest)
    case submitCart(conversationId: String, cartId: String, ExpectedVersionRequest)
    case orders(conversationId: String, limit: Int, offset: Int)
    case order(conversationId: String, requestId: String)
    case merchantOrders(conversationId: String, businessId: String, locationId: String, limit: Int, offset: Int)
    case merchantOrder(conversationId: String, requestId: String)
    case decide(conversationId: String, requestId: String, MerchantDecisionRequest)

    // MARK: Checkout, payment, tracking
    case checkout(conversationId: String, requestId: String, CheckoutRequest)
    case checkoutStatus(conversationId: String, requestId: String)
    case payment(conversationId: String, requestId: String, PaymentMethodRequest)
    case tracking(conversationId: String, requestId: String)
    case merchantTracking(conversationId: String, requestId: String)

    // MARK: Businesses of a conversation
    /// `GET /conversations/{id}/commerce/businesses` → `{ businessIds }` (backend, 11 Nov).
    case conversationBusinesses(conversationId: String)
    /// `POST /businesses/{id}/conversations`, no body: the conversation with that business, idempotent.
    case writeToBusiness(businessId: String)
    /// Core `POST /businesses/{b}/conversations/{c}/messages`: a team member answers for the business.
    case replyAsBusiness(businessId: String, conversationId: String, BusinessReplyRequest)

    // MARK: Management
    case commerceStatistics(businessId: String, locationId: String, from: String, to: String)

    static let prefix = "/chat-core"
}

extension ConversationCommerceEndpoints: APIEndpoint {

    var path: String { Self.prefix + route }

    private var route: String {
        let s = BusinessEndpointSupport.segment
        func commerce(_ conversationId: String) -> String {
            "/conversations/\(s(conversationId))/commerce"
        }
        switch self {
        case .conversationBusinesses(let c):       return commerce(c) + "/businesses"
        case .writeToBusiness(let b):              return "/businesses/\(s(b))/conversations"
        case .replyAsBusiness(let b, let c, _):    return "/businesses/\(s(b))/conversations/\(s(c))/messages"
        case .shareProduct(let c, _):              return commerce(c) + "/products/share"
        case .shareStorefront(let c, _):           return commerce(c) + "/storefront/share"
        case .sharedProduct(let c, let code):      return commerce(c) + "/shared-products/\(s(code))"

        case .createCart(let c, _), .draftCart(let c, _):
            return commerce(c) + "/carts"
        case .cart(let c, let id):                 return commerce(c) + "/carts/\(s(id))"
        case .updateCartItems(let c, let id, _):   return commerce(c) + "/carts/\(s(id))/items"
        case .submitCart(let c, let id, _):        return commerce(c) + "/carts/\(s(id))/submit"
        case .orders(let c, _, _):                 return commerce(c) + "/orders"
        case .order(let c, let id):                return commerce(c) + "/orders/\(s(id))"
        case .merchantOrders(let c, _, _, _, _):   return commerce(c) + "/merchant-orders"
        case .merchantOrder(let c, let id):        return commerce(c) + "/merchant-orders/\(s(id))"
        case .decide(let c, let id, _):            return commerce(c) + "/merchant-orders/\(s(id))/decision"

        case .checkout(let c, let id, _), .checkoutStatus(let c, let id):
            return commerce(c) + "/orders/\(s(id))/checkout"
        case .payment(let c, let id, _):           return commerce(c) + "/orders/\(s(id))/payment"
        case .tracking(let c, let id):             return commerce(c) + "/orders/\(s(id))/tracking"
        case .merchantTracking(let c, let id):     return commerce(c) + "/merchant-orders/\(s(id))/tracking"

        case .commerceStatistics:                  return "/business-statistics/commerce"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .sharedProduct, .draftCart, .cart, .orders, .order, .merchantOrders, .merchantOrder,
             .checkoutStatus, .tracking, .merchantTracking, .commerceStatistics, .conversationBusinesses:
            return .get
        case .shareProduct, .shareStorefront, .createCart, .submitCart, .checkout, .payment, .writeToBusiness, .replyAsBusiness:
            return .post
        case .updateCartItems, .decide:
            return .put
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .draftCart(_, let sharedMessageId):
            return ["sharedMessageId": sharedMessageId]
        // The request lists are bare arrays paged by offset (backend A6).
        case .orders(_, let limit, let offset):
            return ["limit": limit, "offset": offset]
        case .merchantOrders(_, let businessId, let locationId, let limit, let offset):
            return ["businessId": businessId, "locationId": locationId, "limit": limit, "offset": offset]
        case .commerceStatistics(let businessId, let locationId, let from, let to):
            return ["businessId": businessId, "locationId": locationId, "from": from, "to": to]

        case .replyAsBusiness(_, _, let request):  return try? request.toDictionary()
        case .shareProduct(_, let request):        return try? request.toDictionary()
        case .shareStorefront(_, let request):     return try? request.toDictionary()
        case .createCart(_, let request):          return try? request.toDictionary()
        case .updateCartItems(_, _, let request):  return try? request.toDictionary()
        case .submitCart(_, _, let request):       return try? request.toDictionary()
        case .decide(_, _, let request):           return try? request.toDictionary()
        case .checkout(_, _, let request):         return try? request.toDictionary()
        case .payment(_, _, let request):          return try? request.toDictionary()

        case .sharedProduct, .cart, .order, .merchantOrder, .checkoutStatus, .tracking,
             .merchantTracking, .conversationBusinesses, .writeToBusiness:
            return nil
        }
    }

    var headers: [String: String]? { BusinessEndpointSupport.headers }
}

extension ConversationCommerceEndpoints: EndpointPolicyProviding {

    var cachePolicy: EndpointCachePolicy { .noCache }

    var circuitBreakerProfile: CircuitBreakerProfile { .standard }

    var priority: RequestPriority { .medium }

    var timeoutPolicy: EndpointTimeoutPolicy { .standard }

    /// Reads replay. Of the writes, only the two the contract makes safe to
    /// repeat: cart creation (same `clientRequestId`) and checkout (same `id`
    /// and body, §5). A versioned write is never replayed blindly: the second
    /// try would hit its own new version and come back as a conflict.
    var isIdempotent: Bool {
        switch self {
        case .createCart, .checkout, .writeToBusiness, .replyAsBusiness: return true
        default:                     return method == .get
        }
    }

    var rateLimitPolicy: RateLimitPolicy { .standard }
}

/// `CHAT_COMMERCE_003` / `CHAT_COMMERCE_004` arrive in the body of a 409 / 400;
/// the client hands it over instead of a bare status.
extension ConversationCommerceEndpoints: BusinessErrorEnvelopeEndpoint {}
