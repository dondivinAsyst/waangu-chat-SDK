//
//  BusinessServiceDeskRepository.swift
//  FeatureChat
//
//  Customer-service settings from the remote source, mapped to Domain values. A row without an
//  id cannot be edited or deleted, so it is left out.
//

import Foundation

final class BusinessServiceDeskRepository: BusinessServiceDeskRepositoryProtocol, Sendable {

    private let remote: any RemoteBusinessServiceDeskDataSourceProtocol

    init(remote: any RemoteBusinessServiceDeskDataSourceProtocol) {
        self.remote = remote
    }

    // MARK: Quick replies

    func quickReplies() async throws -> [QuickReply] {
        try await remote.cannedResponses().compactMap(Self.reply)
    }

    func saveQuickReply(_ reply: QuickReply, isNew: Bool) async throws -> QuickReply {
        let request = CannedResponseRequest(title: reply.title, content: reply.content,
                                            category: reply.category, shortcut: reply.shortcut)
        let dto = isNew ? try await remote.createCannedResponse(request)
                        : try await remote.updateCannedResponse(id: reply.id, request)
        return Self.reply(dto) ?? reply
    }

    func deleteQuickReply(id: String) async throws { try await remote.deleteCannedResponse(id: id) }

    func render(replyId: String, variables: [String: String]) async throws -> RenderedReply {
        let dto = try await remote.renderCannedResponse(id: replyId, variables: variables)
        return RenderedReply(content: dto.content ?? "", missingVariables: dto.missingVariables ?? [])
    }

    private static func reply(_ dto: CannedResponseDTO) -> QuickReply? {
        guard let id = dto.id else { return nil }
        return QuickReply(id: id, title: dto.title ?? "", content: dto.content ?? "",
                          shortcut: dto.shortcut, category: dto.category)
    }

    // MARK: Tags

    func tags() async throws -> [ConversationTag] { try await remote.tags().compactMap(Self.tag) }

    func saveTag(_ tag: ConversationTag, isNew: Bool) async throws -> ConversationTag {
        let request = TagRequest(name: tag.name, color: tag.color, description: tag.description)
        let dto = isNew ? try await remote.createTag(request) : try await remote.updateTag(id: tag.id, request)
        return Self.tag(dto) ?? tag
    }

    func deleteTag(id: String) async throws { try await remote.deleteTag(id: id) }

    private static func tag(_ dto: TagDTO) -> ConversationTag? {
        guard let id = dto.id else { return nil }
        return ConversationTag(id: id, name: dto.name ?? "", color: dto.color, description: dto.description)
    }

    // MARK: Welcome and away messages

    func autoMessages() async throws -> AutoMessagesConfig { Self.config(try await remote.offlineExperience()) }

    func saveAutoMessages(_ config: AutoMessagesConfig) async throws -> AutoMessagesConfig {
        Self.config(try await remote.saveOfflineExperience(OfflineExperienceRequest(
            enabled: config.enabled, awayMessage: config.awayMessage,
            welcomeMessage: config.welcomeMessage, businessHoursPolicyId: config.businessHoursPolicyId)))
    }

    private static func config(_ dto: OfflineExperienceDTO) -> AutoMessagesConfig {
        AutoMessagesConfig(enabled: dto.enabled ?? false, welcomeMessage: dto.welcomeMessage ?? "",
                           awayMessage: dto.awayMessage ?? "", businessHoursPolicyId: dto.businessHoursPolicyId)
    }

    // MARK: Service hours

    func serviceHours() async throws -> [ServiceHours] { try await remote.serviceHours().compactMap(Self.hours) }

    func saveServiceHours(_ hours: ServiceHours, isNew: Bool) async throws -> ServiceHours {
        let dto: BusinessHoursDTO
        if isNew {
            dto = try await remote.createServiceHours(CreateHoraireRequest(
                name: hours.name, timezone: hours.timezone, absenceMessage: hours.absenceMessage,
                active: hours.active, workingDays: hours.workingDays))
        } else {
            dto = try await remote.updateServiceHours(UpdateHoraireRequest(
                id: hours.id, name: hours.name, timezone: hours.timezone, absenceMessage: hours.absenceMessage,
                active: hours.active, workingDays: hours.workingDays))
        }
        return Self.hours(dto) ?? hours
    }

    func holidays(serviceHoursId: String) async throws -> [ServiceHoliday] {
        try await remote.holidays(businessHoursId: serviceHoursId).compactMap(Self.holiday)
    }

    func addHoliday(serviceHoursId: String, date: String, name: String) async throws -> ServiceHoliday {
        let dto = try await remote.createHoliday(CreateHolidayRequest(businessHoursId: serviceHoursId, date: date, name: name))
        return Self.holiday(dto) ?? ServiceHoliday(id: UUID().uuidString.lowercased(), date: date, name: name)
    }

    func deleteHoliday(id: String) async throws { try await remote.deleteHoliday(id: id) }

    private static func hours(_ dto: BusinessHoursDTO) -> ServiceHours? {
        guard let id = dto.id else { return nil }
        return ServiceHours(id: id, name: dto.name ?? "", timezone: dto.timezone, absenceMessage: dto.absenceMessage ?? "",
                            active: dto.active ?? false, workingDays: dto.workingDays ?? [])
    }

    private static func holiday(_ dto: HolidayDTO) -> ServiceHoliday? {
        guard let id = dto.id, let date = dto.date else { return nil }
        return ServiceHoliday(id: id, date: date, name: dto.name ?? "")
    }

    // MARK: Inbox views

    func inboxViews() async throws -> [InboxView] { try await remote.inboxViews().compactMap(Self.view) }

    func saveInboxView(_ view: InboxView, isNew: Bool) async throws -> InboxView {
        let request = InboxViewRequest(name: view.name, description: view.description, bucket: view.bucket,
                                       priority: view.priority, status: view.status)
        let dto = isNew ? try await remote.createInboxView(request) : try await remote.updateInboxView(id: view.id, request)
        return Self.view(dto) ?? view
    }

    func deleteInboxView(id: String) async throws { try await remote.deleteInboxView(id: id) }

    private static func view(_ dto: InboxViewDTO) -> InboxView? {
        guard let id = dto.viewId else { return nil }
        return InboxView(id: id, name: dto.name ?? "", description: dto.description, bucket: dto.bucket ?? "",
                         priority: dto.priority, status: dto.status, isSystem: dto.system ?? false)
    }

    // MARK: Devices

    func myDevices() async throws -> [UserDevice] {
        try await remote.myDevices().compactMap { dto in
            guard let id = dto.id ?? dto.deviceId else { return nil }
            return UserDevice(id: id, platform: dto.platform, model: dto.model, appVersion: dto.appVersion,
                              city: dto.city, country: dto.country, lastSeen: dto.lastSeen, isBlocked: dto.isBlocked ?? false)
        }
    }
}
