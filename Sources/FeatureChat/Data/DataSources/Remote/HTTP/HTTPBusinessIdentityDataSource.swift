//
//  HTTPBusinessIdentityDataSource.swift
//  FeatureChat
//
//  Identity Business routes on the chat HTTP client.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

/// The HTTP client keeps what it already does (token, retry per declared
/// idempotence, circuit breaker). This source reads the envelope and names the failure.
final class HTTPBusinessIdentityDataSource: RemoteBusinessIdentityDataSourceProtocol, Sendable {

    private typealias Endpoint = BusinessIdentityEndpoints
    private typealias Reader = BusinessEnvelopeReader

    private let httpClient: APIClientProtocol
    private let session: @Sendable () -> BusinessEnvelopeReader.SessionIdentity

    /// - Parameter session: who is logged in, to check each Identity Business
    ///   envelope against (§1). Read at each call.
    init(
        httpClient: APIClientProtocol,
        session: @escaping @Sendable () -> BusinessEnvelopeReader.SessionIdentity = {
            BusinessEnvelopeReader.SessionIdentity(
                tenantId: CurrentSessionInfo.shared.tenantId,
                userId: CurrentSessionInfo.shared.userId
            )
        }
    ) {
        self.httpClient = httpClient
        self.session = session
    }

    // MARK: - Spaces

    func myBusinesses(limit: Int, offset: Int) async throws -> BusinessOffsetPageDTO<BusinessProfileDTO> {
        try await result(.myBusinesses(limit: limit, offset: offset))
    }

    /// `data` is the list itself, without `result` (§2).
    func categories() async throws -> [BusinessCategoryDTO] {
        try await BusinessErrorMapper.capture(isWrite: false) {
            let response: IdentityAPIResponse<[BusinessCategoryDTO]> =
                try await httpClient.request(endpoint: Endpoint.categories)
            return try Reader.data(response)
        }
    }

    func createBusiness(_ request: CreateBusinessRequest) async throws {
        try await acknowledge(.createBusiness(request))
    }

    func business(businessId: String) async throws -> BusinessProfileDTO {
        try await result(.business(businessId: businessId))
    }

    func updateBusiness(businessId: String, _ request: UpdateBusinessRequest) async throws {
        try await acknowledge(.updateBusiness(businessId: businessId, request))
    }

    func setStatus(businessId: String, _ request: BusinessStatusRequest) async throws {
        try await acknowledge(.setStatus(businessId: businessId, request))
    }

    // MARK: - Locations and hours

    func locations(businessId: String) async throws -> BusinessOffsetPageDTO<BusinessLocationDTO> {
        try await result(.locations(businessId: businessId))
    }

    func createLocation(businessId: String, _ request: CreateBusinessLocationRequest) async throws {
        try await acknowledge(.createLocation(businessId: businessId, request))
    }

    func location(businessId: String, locationId: String) async throws -> BusinessLocationDTO {
        try await result(.location(businessId: businessId, locationId: locationId))
    }

    func updateLocation(businessId: String, locationId: String,
                        _ request: UpdateBusinessLocationRequest) async throws {
        try await acknowledge(.updateLocation(businessId: businessId, locationId: locationId, request))
    }

    func hours(businessId: String, locationId: String) async throws -> OpeningHoursDTO {
        try await result(.hours(businessId: businessId, locationId: locationId))
    }

    func setHours(businessId: String, locationId: String, _ request: OpeningHoursRequest) async throws {
        try await acknowledge(.setHours(businessId: businessId, locationId: locationId, request))
    }

    // MARK: - Team and invitations

    func members(businessId: String, limit: Int, offset: Int) async throws -> BusinessOffsetPageDTO<BusinessMemberDTO> {
        try await result(.members(businessId: businessId, limit: limit, offset: offset))
    }

    func updateMember(businessId: String, memberId: String,
                      _ request: UpdateBusinessMemberRoleRequest) async throws {
        try await acknowledge(.updateMember(businessId: businessId, memberId: memberId, request))
    }

    func removeMember(businessId: String, memberId: String) async throws {
        try await acknowledge(.removeMember(businessId: businessId, memberId: memberId))
    }

    func invite(businessId: String, _ request: CreateBusinessInvitationRequest) async throws {
        try await acknowledge(.invite(businessId: businessId, request))
    }

    func invitations(businessId: String) async throws -> BusinessOffsetPageDTO<BusinessInvitationDTO> {
        try await result(.invitations(businessId: businessId))
    }

    func cancelInvitation(businessId: String, invitationId: String) async throws {
        try await acknowledge(.cancelInvitation(businessId: businessId, invitationId: invitationId))
    }

    func myInvitations() async throws -> BusinessOffsetPageDTO<BusinessInvitationDTO> {
        try await result(.myInvitations)
    }

    func acceptInvitation(invitationId: String) async throws {
        try await acknowledge(.acceptInvitation(invitationId: invitationId))
    }

    func declineInvitation(invitationId: String) async throws {
        try await acknowledge(.declineInvitation(invitationId: invitationId))
    }

    // MARK: - Storefront, directory, contact link

    func setStorefront(businessId: String,
                       _ request: StorefrontVisibilityRequest) async throws -> StorefrontVisibilityDTO {
        try await result(.setStorefront(businessId: businessId, request))
    }

    func setDirectory(businessId: String, _ request: DirectoryListingRequest) async throws -> DirectoryListingDTO {
        try await result(.setDirectory(businessId: businessId, request))
    }

    func directory(query: String?, category: String?, limit: Int, offset: Int) async throws
        -> BusinessOffsetPageDTO<BusinessProfileDTO> {
        try await result(.directory(query: query, category: category, limit: limit, offset: offset))
    }

    func storefront(businessId: String, limit: Int?, offset: Int?) async throws -> BusinessProfileDTO {
        try await result(.storefront(businessId: businessId, limit: limit, offset: offset))
    }

    func storefrontLocation(businessId: String, locationId: String) async throws -> BusinessLocationDTO {
        try await result(.storefrontLocation(businessId: businessId, locationId: locationId))
    }

    func contactLink(businessId: String, target: String, text: String?) async throws -> BusinessContactLinkDTO {
        try await result(.contactLink(businessId: businessId, target: target, text: text))
    }

    // MARK: - Envelope

    private func result<Result: Decodable>(_ endpoint: Endpoint) async throws -> Result {
        try await BusinessErrorMapper.capture(isWrite: endpoint.method != .get) {
            let response: IdentityAPIResponse<BusinessIdentityDataDTO<Result>> =
                try await httpClient.request(endpoint: endpoint)
            return try Reader.result(response, session: session())
        }
    }

    /// A write whose `result` the contract does not describe: any `result` is accepted.
    private func acknowledge(_ endpoint: Endpoint) async throws {
        try await BusinessErrorMapper.capture(isWrite: true) {
            let response: IdentityAPIResponse<BusinessIdentityDataDTO<JSONValue>> =
                try await httpClient.request(endpoint: endpoint)
            try Reader.acknowledge(response, session: session())
        }
    }
}
