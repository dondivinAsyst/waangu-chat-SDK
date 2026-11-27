//
//  RepliesViewModel.swift
//  FeatureChat
//
//  « Réponses et étiquettes » (design v5 · S2, BUSINESS-07/06): quick replies with their
//  shortcut and `{variables}`, the server's preview of a reply, and the tenant's tags.
//

import Foundation

@MainActor
final class RepliesViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var replies: [QuickReply] = []
    @Published private(set) var tags: [ConversationTag] = []
    @Published private(set) var preview: RenderedReply?
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var notice: String?

    private let useCases: any BusinessServiceDeskUseCasesProtocol

    init(business: BusinessSummary, useCases: any BusinessServiceDeskUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    /// Only owners and admins edit; an employee uses the replies (design R2).
    var canEdit: Bool { business.role?.allows(.manageInvitations) ?? false }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            replies = try await useCases.quickReplies()
            tags = try await useCases.tags()
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    /// The `{names}` a reply's text asks for, in order, once each.
    static func variables(in content: String) -> [String] {
        var seen: [String] = []
        var rest = Substring(content)
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            let name = String(rest[rest.index(after: open)..<close]).trimmingCharacters(in: .whitespaces)
            if !name.isEmpty, !seen.contains(name) { seen.append(name) }
            rest = rest[rest.index(after: close)...]
        }
        return seen
    }

    func saveReply(_ reply: QuickReply, isNew: Bool) async -> Bool {
        await run {
            let saved = try await self.useCases.saveQuickReply(reply, isNew: isNew)
            if let index = self.replies.firstIndex(where: { $0.id == saved.id }) { self.replies[index] = saved } else { self.replies.append(saved) }
        }
    }

    func deleteReply(_ reply: QuickReply) async -> Bool {
        await run {
            try await self.useCases.deleteQuickReply(id: reply.id)
            self.replies.removeAll { $0.id == reply.id }
        }
    }

    /// The server fills the variables and lists the missing ones (render route; nothing is sent).
    func render(_ reply: QuickReply, values: [String: String]) async {
        do {
            preview = try await useCases.render(replyId: reply.id, variables: values.filter { !$0.value.isEmpty })
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func clearPreview() { preview = nil }

    func saveTag(_ tag: ConversationTag, isNew: Bool) async -> Bool {
        await run {
            let saved = try await self.useCases.saveTag(tag, isNew: isNew)
            if let index = self.tags.firstIndex(where: { $0.id == saved.id }) { self.tags[index] = saved } else { self.tags.append(saved) }
        }
    }

    func deleteTag(_ tag: ConversationTag) async -> Bool {
        await run {
            try await self.useCases.deleteTag(id: tag.id)
            self.tags.removeAll { $0.id == tag.id }
        }
    }

    private func run(_ work: () async throws -> Void) async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await work()
            return true
        } catch {
            notice = BusinessStrings.message(for: error)
            return false
        }
    }
}
