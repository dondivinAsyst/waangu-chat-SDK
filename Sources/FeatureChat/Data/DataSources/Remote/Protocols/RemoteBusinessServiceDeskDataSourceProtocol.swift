//
//  RemoteBusinessServiceDeskDataSourceProtocol.swift
//  FeatureChat
//
//  The customer-service routes, as DTOs.
//

import Foundation

protocol RemoteBusinessServiceDeskDataSourceProtocol: Sendable {
    func cannedResponses() async throws -> [CannedResponseDTO]
    func createCannedResponse(_ request: CannedResponseRequest) async throws -> CannedResponseDTO
    func updateCannedResponse(id: String, _ request: CannedResponseRequest) async throws -> CannedResponseDTO
    func deleteCannedResponse(id: String) async throws
    func renderCannedResponse(id: String, variables: [String: String]) async throws -> RenderedCannedResponseDTO

    func tags() async throws -> [TagDTO]
    func createTag(_ request: TagRequest) async throws -> TagDTO
    func updateTag(id: String, _ request: TagRequest) async throws -> TagDTO
    func deleteTag(id: String) async throws

    func offlineExperience() async throws -> OfflineExperienceDTO
    func saveOfflineExperience(_ request: OfflineExperienceRequest) async throws -> OfflineExperienceDTO

    func serviceHours() async throws -> [BusinessHoursDTO]
    func createServiceHours(_ request: CreateHoraireRequest) async throws -> BusinessHoursDTO
    func updateServiceHours(_ request: UpdateHoraireRequest) async throws -> BusinessHoursDTO
    func holidays(businessHoursId: String) async throws -> [HolidayDTO]
    func createHoliday(_ request: CreateHolidayRequest) async throws -> HolidayDTO
    func deleteHoliday(id: String) async throws

    func myDevices() async throws -> [DeviceDTO]

    func inboxViews() async throws -> [InboxViewDTO]
    func createInboxView(_ request: InboxViewRequest) async throws -> InboxViewDTO
    func updateInboxView(id: String, _ request: InboxViewRequest) async throws -> InboxViewDTO
    func deleteInboxView(id: String) async throws
}
