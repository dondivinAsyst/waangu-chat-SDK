//
//  BusinessServiceDeskUseCases.swift
//  FeatureChat
//
//  What the « Service client » screens may do. Permissions are the server's (config.edit,
//  conversation.macro.manage / .use, conversation.tag): a refusal comes back as a 403 the
//  screens show once, without retrying.
//

import Foundation

protocol BusinessServiceDeskUseCasesProtocol: Sendable {
    func quickReplies() async throws -> [QuickReply]
    func saveQuickReply(_ reply: QuickReply, isNew: Bool) async throws -> QuickReply
    func deleteQuickReply(id: String) async throws
    func render(replyId: String, variables: [String: String]) async throws -> RenderedReply

    func tags() async throws -> [ConversationTag]
    func saveTag(_ tag: ConversationTag, isNew: Bool) async throws -> ConversationTag
    func deleteTag(id: String) async throws

    func autoMessages() async throws -> AutoMessagesConfig
    func saveAutoMessages(_ config: AutoMessagesConfig) async throws -> AutoMessagesConfig
    func serviceHours() async throws -> [ServiceHours]
    func saveServiceHours(_ hours: ServiceHours, isNew: Bool) async throws -> ServiceHours
    func holidays(serviceHoursId: String) async throws -> [ServiceHoliday]
    func addHoliday(serviceHoursId: String, date: String, name: String) async throws -> ServiceHoliday
    func deleteHoliday(id: String) async throws

    func inboxViews() async throws -> [InboxView]
    func saveInboxView(_ view: InboxView, isNew: Bool) async throws -> InboxView
    func deleteInboxView(id: String) async throws

    func myDevices() async throws -> [UserDevice]
}

struct BusinessServiceDeskUseCases: BusinessServiceDeskUseCasesProtocol {

    private let repository: any BusinessServiceDeskRepositoryProtocol

    init(repository: any BusinessServiceDeskRepositoryProtocol) {
        self.repository = repository
    }

    func quickReplies() async throws -> [QuickReply] { try await repository.quickReplies() }

    func saveQuickReply(_ reply: QuickReply, isNew: Bool) async throws -> QuickReply {
        let title = reply.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let content = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw BusinessError.invalidInput(field: "title") }
        guard !content.isEmpty else { throw BusinessError.invalidInput(field: "content") }
        var cleaned = reply
        cleaned.title = title
        cleaned.content = content
        cleaned.shortcut = reply.shortcut.map { $0.hasPrefix("/") ? $0 : "/" + $0 }.flatMap { $0.count > 1 ? $0 : nil }
        return try await repository.saveQuickReply(cleaned, isNew: isNew)
    }

    func deleteQuickReply(id: String) async throws { try await repository.deleteQuickReply(id: id) }

    func render(replyId: String, variables: [String: String]) async throws -> RenderedReply {
        try await repository.render(replyId: replyId, variables: variables)
    }

    func tags() async throws -> [ConversationTag] { try await repository.tags() }

    func saveTag(_ tag: ConversationTag, isNew: Bool) async throws -> ConversationTag {
        guard !tag.name.trimmingCharacters(in: .whitespaces).isEmpty else { throw BusinessError.invalidInput(field: "name") }
        return try await repository.saveTag(tag, isNew: isNew)
    }

    func deleteTag(id: String) async throws { try await repository.deleteTag(id: id) }

    func autoMessages() async throws -> AutoMessagesConfig { try await repository.autoMessages() }

    func saveAutoMessages(_ config: AutoMessagesConfig) async throws -> AutoMessagesConfig {
        try await repository.saveAutoMessages(config)
    }

    func serviceHours() async throws -> [ServiceHours] { try await repository.serviceHours() }

    func saveServiceHours(_ hours: ServiceHours, isNew: Bool) async throws -> ServiceHours {
        try await repository.saveServiceHours(hours, isNew: isNew)
    }

    func holidays(serviceHoursId: String) async throws -> [ServiceHoliday] {
        try await repository.holidays(serviceHoursId: serviceHoursId)
    }

    func addHoliday(serviceHoursId: String, date: String, name: String) async throws -> ServiceHoliday {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { throw BusinessError.invalidInput(field: "name") }
        return try await repository.addHoliday(serviceHoursId: serviceHoursId, date: date, name: name)
    }

    func deleteHoliday(id: String) async throws { try await repository.deleteHoliday(id: id) }

    func inboxViews() async throws -> [InboxView] { try await repository.inboxViews() }

    func saveInboxView(_ view: InboxView, isNew: Bool) async throws -> InboxView {
        guard !view.isSystem else { throw BusinessError.invalidInput(field: "system") }
        guard !view.name.trimmingCharacters(in: .whitespaces).isEmpty else { throw BusinessError.invalidInput(field: "name") }
        return try await repository.saveInboxView(view, isNew: isNew)
    }

    func deleteInboxView(id: String) async throws { try await repository.deleteInboxView(id: id) }

    func myDevices() async throws -> [UserDevice] { try await repository.myDevices() }
}
