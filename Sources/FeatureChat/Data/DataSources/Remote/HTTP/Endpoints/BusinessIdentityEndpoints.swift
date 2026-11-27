//
//  BusinessIdentityEndpoints.swift
//  FeatureChat
//
//  Identity routes of Business V3 — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2, §3.
//  Prefix `/identity`, like `CommunityEndpoints`. `B = /businesses/{businessId}`.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum BusinessIdentityEndpoints {

    // MARK: Spaces
    case myBusinesses(limit: Int, offset: Int)
    case categories
    case createBusiness(CreateBusinessRequest)
    case business(businessId: String)
    case updateBusiness(businessId: String, UpdateBusinessRequest)
    case setStatus(businessId: String, BusinessStatusRequest)
    case authorization(businessId: String)

    // MARK: Locations and hours
    case locations(businessId: String)
    case createLocation(businessId: String, CreateBusinessLocationRequest)
    case location(businessId: String, locationId: String)
    case updateLocation(businessId: String, locationId: String, UpdateBusinessLocationRequest)
    case hours(businessId: String, locationId: String)
    case setHours(businessId: String, locationId: String, OpeningHoursRequest)

    // MARK: Team and invitations
    case members(businessId: String, limit: Int, offset: Int)
    case updateMember(businessId: String, memberId: String, UpdateBusinessMemberRoleRequest)
    case removeMember(businessId: String, memberId: String)
    case invite(businessId: String, CreateBusinessInvitationRequest)
    case invitations(businessId: String)
    case cancelInvitation(businessId: String, invitationId: String)
    case myInvitations
    case acceptInvitation(invitationId: String)
    case declineInvitation(invitationId: String)

    // MARK: Storefront, directory, contact link
    case setStorefront(businessId: String, StorefrontVisibilityRequest)
    case setDirectory(businessId: String, DirectoryListingRequest)
    case directory(query: String?, category: String?, limit: Int, offset: Int)
    case storefront(businessId: String, limit: Int?, offset: Int?)
    case storefrontLocation(businessId: String, locationId: String)
    case contactLink(businessId: String, target: String, text: String?)

    static let prefix = "/identity"
}

extension BusinessIdentityEndpoints: APIEndpoint {

    var path: String { Self.prefix + route }

    private var route: String {
        let s = BusinessEndpointSupport.segment
        switch self {
        case .myBusinesses, .createBusiness:              return "/businesses"
        case .categories:                                 return "/businesses/categories"
        case .business(let b), .updateBusiness(let b, _): return "/businesses/\(s(b))"
        case .setStatus(let b, _):                        return "/businesses/\(s(b))/status"
        case .authorization(let b):                       return "/businesses/\(s(b))/authorization"

        case .locations(let b), .createLocation(let b, _):
            return "/businesses/\(s(b))/locations"
        case .location(let b, let l), .updateLocation(let b, let l, _):
            return "/businesses/\(s(b))/locations/\(s(l))"
        case .hours(let b, let l), .setHours(let b, let l, _):
            return "/businesses/\(s(b))/locations/\(s(l))/hours"

        case .members(let b, _, _):                       return "/businesses/\(s(b))/members"
        case .updateMember(let b, let m, _), .removeMember(let b, let m):
            return "/businesses/\(s(b))/members/\(s(m))"
        case .invite(let b, _), .invitations(let b):      return "/businesses/\(s(b))/invitations"
        case .cancelInvitation(let b, let i):             return "/businesses/\(s(b))/invitations/\(s(i))"
        case .myInvitations:                              return "/businesses/invitations/me"
        case .acceptInvitation(let i):                    return "/businesses/invitations/\(s(i))/accept"
        case .declineInvitation(let i):                   return "/businesses/invitations/\(s(i))/decline"

        case .setStorefront(let b, _), .storefront(let b, _, _):
            return "/businesses/\(s(b))/storefront"
        case .setDirectory(let b, _):                     return "/businesses/\(s(b))/directory"
        case .directory:                                  return "/businesses/directory"
        case .storefrontLocation(let b, let l):           return "/businesses/\(s(b))/storefront/locations/\(s(l))"
        case .contactLink(let b, _, _):                   return "/businesses/\(s(b))/contact-link"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .myBusinesses, .categories, .business, .authorization, .locations, .location, .hours,
             .members, .invitations, .myInvitations, .directory, .storefront, .storefrontLocation,
             .contactLink:
            return .get
        case .createBusiness, .createLocation, .invite, .acceptInvitation, .declineInvitation:
            return .post
        case .setStatus, .setHours, .setStorefront, .setDirectory:
            return .put
        case .updateBusiness, .updateLocation, .updateMember:
            return .patch
        case .removeMember, .cancelInvitation:
            return .delete
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .myBusinesses(let limit, let offset):
            return ["limit": limit, "offset": offset]
        case .directory(let query, let category, let limit, let offset):
            return BusinessEndpointSupport.query(
                ["q": query, "category": category, "limit": limit, "offset": offset])
        case .storefront(_, let limit, let offset):
            return BusinessEndpointSupport.query(["limit": limit, "offset": offset])
        case .contactLink(_, let target, let text):
            return BusinessEndpointSupport.query(["target": target, "text": text])
        case .members(_, let limit, let offset):
            return ["limit": limit, "offset": offset]

        case .createBusiness(let request):      return try? request.toDictionary()
        case .updateBusiness(_, let request):   return try? request.toDictionary()
        case .setStatus(_, let request):        return try? request.toDictionary()
        case .createLocation(_, let request):   return try? request.toDictionary()
        case .updateLocation(_, _, let request): return try? request.toDictionary()
        case .setHours(_, _, let request):      return try? request.toDictionary()
        case .updateMember(_, _, let request):  return try? request.toDictionary()
        case .invite(_, let request):           return try? request.toDictionary()
        case .setStorefront(_, let request):    return try? request.toDictionary()
        case .setDirectory(_, let request):     return try? request.toDictionary()

        // Accept and decline send an empty body (§8.3).
        case .categories, .business, .authorization, .locations, .location, .hours,
             .removeMember, .invitations, .cancelInvitation, .myInvitations, .acceptInvitation,
             .declineInvitation, .storefrontLocation:
            return nil
        }
    }

    var headers: [String: String]? { BusinessEndpointSupport.headers }
}

extension BusinessIdentityEndpoints: EndpointPolicyProviding {

    var cachePolicy: EndpointCachePolicy { .noCache }

    var circuitBreakerProfile: CircuitBreakerProfile { .standard }

    var priority: RequestPriority { .medium }

    var timeoutPolicy: EndpointTimeoutPolicy { .standard }

    /// Reads replay after a network failure; writes do not, like `CommunityEndpoints`.
    var isIdempotent: Bool { method == .get }

    var rateLimitPolicy: RateLimitPolicy { .standard }
}
