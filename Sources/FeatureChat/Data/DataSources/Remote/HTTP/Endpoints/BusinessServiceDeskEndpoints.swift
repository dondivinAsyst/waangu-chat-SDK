//
//  BusinessServiceDeskEndpoints.swift
//  FeatureChat
//
//  Customer-service routes of the design's « Service client » screens. Three families, each with
//  the prefix its siblings already use: Core under `/chat-core` (BUSINESS-06/07/08), Identity
//  under `/identity` (BUSINESS-09, 19.3), Projection under `/api/v1` (BUSINESS-06.3).
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

enum BusinessServiceDeskEndpoints {

    // MARK: Core
    case cannedResponses
    case createCannedResponse(CannedResponseRequest)
    case updateCannedResponse(id: String, CannedResponseRequest)
    case deleteCannedResponse(id: String)
    case renderCannedResponse(id: String, RenderCannedResponseRequest)
    case tags
    case createTag(TagRequest)
    case updateTag(id: String, TagRequest)
    case deleteTag(id: String)
    case offlineExperience
    case saveOfflineExperience(OfflineExperienceRequest)

    // MARK: Identity
    case serviceHours
    case createServiceHours(CreateHoraireRequest)
    case updateServiceHours(UpdateHoraireRequest)
    case holidays(businessHoursId: String)
    case createHoliday(CreateHolidayRequest)
    case deleteHoliday(IdRequest)
    case myDevices

    // MARK: Projection
    case inboxViews
    case createInboxView(InboxViewRequest)
    case updateInboxView(id: String, InboxViewRequest)
    case deleteInboxView(id: String)
}

extension BusinessServiceDeskEndpoints: APIEndpoint {

    var path: String {
        let s = BusinessEndpointSupport.segment
        switch self {
        case .cannedResponses, .createCannedResponse:      return "/chat-core/canned-responses"
        case .updateCannedResponse(let id, _), .deleteCannedResponse(let id):
            return "/chat-core/canned-responses/\(s(id))"
        case .renderCannedResponse(let id, _):            return "/chat-core/canned-responses/\(s(id))/render"
        case .tags, .createTag:                           return "/chat-core/tags"
        case .updateTag(let id, _), .deleteTag(let id):   return "/chat-core/tags/\(s(id))"
        case .offlineExperience, .saveOfflineExperience:  return "/chat-core/offline-experience/config"
        case .serviceHours, .createServiceHours, .updateServiceHours: return "/identity/horaire"
        case .holidays:                                   return "/identity/horaire/holidays/list"
        case .createHoliday, .deleteHoliday:              return "/identity/horaire/holidays"
        case .myDevices:                                  return "/identity/devices/me"
        case .inboxViews, .createInboxView:               return "/chat-core/workspace/inbox/views"
        case .updateInboxView(let id, _), .deleteInboxView(let id):
            return "/chat-core/workspace/inbox/views/\(s(id))"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .cannedResponses, .tags, .offlineExperience, .serviceHours, .holidays, .myDevices, .inboxViews:
            return .get
        case .createCannedResponse, .renderCannedResponse, .createTag, .createServiceHours,
             .createHoliday, .createInboxView:
            return .post
        case .updateCannedResponse, .updateTag, .saveOfflineExperience, .updateServiceHours, .updateInboxView:
            return .put
        case .deleteCannedResponse, .deleteTag, .deleteHoliday, .deleteInboxView:
            return .delete
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .createCannedResponse(let r), .updateCannedResponse(_, let r): return try? r.toDictionary()
        case .renderCannedResponse(_, let r):   return try? r.toDictionary()
        case .createTag(let r), .updateTag(_, let r): return try? r.toDictionary()
        case .saveOfflineExperience(let r):     return try? r.toDictionary()
        case .createServiceHours(let r):        return try? r.toDictionary()
        case .updateServiceHours(let r):        return try? r.toDictionary()
        case .holidays(let id):                 return ["businessHoursId": id]
        case .createHoliday(let r):             return try? r.toDictionary()
        case .deleteHoliday(let r):             return try? r.toDictionary()
        case .myDevices, .serviceHours:         return ["page": 0, "size": 50]
        case .createInboxView(let r), .updateInboxView(_, let r): return try? r.toDictionary()
        case .cannedResponses, .deleteCannedResponse, .tags, .deleteTag, .offlineExperience,
             .inboxViews, .deleteInboxView:
            return nil
        }
    }

    var headers: [String: String]? { BusinessEndpointSupport.headers }
}
