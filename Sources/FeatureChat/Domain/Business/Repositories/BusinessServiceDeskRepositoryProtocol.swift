//
//  BusinessServiceDeskRepositoryProtocol.swift
//  FeatureChat
//
//  Customer-service settings: quick replies, tags, welcome and away messages, service hours and
//  holidays, inbox views, and my devices.
//

import Foundation

protocol BusinessServiceDeskRepositoryProtocol: Sendable {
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
