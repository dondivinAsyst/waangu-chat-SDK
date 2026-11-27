//
//  HTTPBusinessServiceDeskDataSource.swift
//  FeatureChat
//
//  Customer-service routes on the chat HTTP client. Each family reads its own envelope: Core
//  `{ success, data, error }`, Identity direct `{ message, status, data }`, Projection
//  `{ success, data }`. Refusals are named by `BusinessErrorMapper`, as for every Business call.
//

import Foundation
import WaanguCoreKit
import WaanguNetworkKit

final class HTTPBusinessServiceDeskDataSource: RemoteBusinessServiceDeskDataSourceProtocol, Sendable {

    private typealias Endpoint = BusinessServiceDeskEndpoints
    private let httpClient: APIClientProtocol

    init(httpClient: APIClientProtocol) {
        self.httpClient = httpClient
    }

    // MARK: Core

    func cannedResponses() async throws -> [CannedResponseDTO] { try await core(.cannedResponses) }
    func createCannedResponse(_ request: CannedResponseRequest) async throws -> CannedResponseDTO {
        try await core(.createCannedResponse(request))
    }
    func updateCannedResponse(id: String, _ request: CannedResponseRequest) async throws -> CannedResponseDTO {
        try await core(.updateCannedResponse(id: id, request))
    }
    func deleteCannedResponse(id: String) async throws { try await coreAck(.deleteCannedResponse(id: id)) }
    func renderCannedResponse(id: String, variables: [String: String]) async throws -> RenderedCannedResponseDTO {
        try await core(.renderCannedResponse(id: id, RenderCannedResponseRequest(variables: variables)))
    }

    func tags() async throws -> [TagDTO] { try await core(.tags) }
    func createTag(_ request: TagRequest) async throws -> TagDTO { try await core(.createTag(request)) }
    func updateTag(id: String, _ request: TagRequest) async throws -> TagDTO { try await core(.updateTag(id: id, request)) }
    func deleteTag(id: String) async throws { try await coreAck(.deleteTag(id: id)) }

    func offlineExperience() async throws -> OfflineExperienceDTO { try await core(.offlineExperience) }
    func saveOfflineExperience(_ request: OfflineExperienceRequest) async throws -> OfflineExperienceDTO {
        try await core(.saveOfflineExperience(request))
    }

    // MARK: Identity

    func serviceHours() async throws -> [BusinessHoursDTO] { try await identity(.serviceHours) }
    func createServiceHours(_ request: CreateHoraireRequest) async throws -> BusinessHoursDTO {
        try await identity(.createServiceHours(request))
    }
    func updateServiceHours(_ request: UpdateHoraireRequest) async throws -> BusinessHoursDTO {
        try await identity(.updateServiceHours(request))
    }
    func holidays(businessHoursId: String) async throws -> [HolidayDTO] {
        try await identity(.holidays(businessHoursId: businessHoursId))
    }
    func createHoliday(_ request: CreateHolidayRequest) async throws -> HolidayDTO { try await identity(.createHoliday(request)) }
    func deleteHoliday(id: String) async throws {
        try await BusinessErrorMapper.capture(isWrite: true) {
            let _: IdentityAPIResponse<JSONValue> = try await httpClient.request(endpoint: Endpoint.deleteHoliday(IdRequest(id: id)))
        }
    }
    func myDevices() async throws -> [DeviceDTO] { try await identity(.myDevices) }

    // MARK: Projection

    func inboxViews() async throws -> [InboxViewDTO] { try await projection(.inboxViews) }
    func createInboxView(_ request: InboxViewRequest) async throws -> InboxViewDTO { try await projection(.createInboxView(request)) }
    func updateInboxView(id: String, _ request: InboxViewRequest) async throws -> InboxViewDTO {
        try await projection(.updateInboxView(id: id, request))
    }
    func deleteInboxView(id: String) async throws {
        try await BusinessErrorMapper.capture(isWrite: true) {
            let response: ProjectionEnvelopeDTO<JSONValue> = try await httpClient.request(endpoint: Endpoint.deleteInboxView(id: id))
            guard response.success != false else { throw BusinessError.server(code: nil, message: response.message) }
        }
    }

    // MARK: Envelopes

    private func core<Payload: Decodable>(_ endpoint: Endpoint) async throws -> Payload {
        try await BusinessErrorMapper.capture(isWrite: endpoint.method != .get) {
            let response: ChatCoreAPIResponse<Payload> = try await httpClient.request(endpoint: endpoint)
            return try BusinessEnvelopeReader.payload(response)
        }
    }

    private func coreAck(_ endpoint: Endpoint) async throws {
        try await BusinessErrorMapper.capture(isWrite: true) {
            let response: ChatCoreAPIResponse<JSONValue> = try await httpClient.request(endpoint: endpoint)
            try BusinessEnvelopeReader.acknowledge(response)
        }
    }

    private func identity<Payload: Decodable>(_ endpoint: Endpoint) async throws -> Payload {
        try await BusinessErrorMapper.capture(isWrite: endpoint.method != .get) {
            let response: IdentityAPIResponse<Payload> = try await httpClient.request(endpoint: endpoint)
            return try BusinessEnvelopeReader.data(response)
        }
    }

    private func projection<Payload: Decodable>(_ endpoint: Endpoint) async throws -> Payload {
        try await BusinessErrorMapper.capture(isWrite: endpoint.method != .get) {
            let response: ProjectionEnvelopeDTO<Payload> = try await httpClient.request(endpoint: endpoint)
            guard response.success != false, let data = response.data else {
                throw BusinessError.server(code: nil, message: response.message)
            }
            return data
        }
    }
}
