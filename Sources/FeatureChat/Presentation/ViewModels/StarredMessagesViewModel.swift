// FeatureChat/Presentation/ViewModels/StarredMessagesViewModel.swift
//
// MESSENGER-05.7 — the Starred messages list, from Settings.

import Foundation

/// One row of the list, ready to draw.
struct StarredMessageRow: Identifiable, Equatable {
    let id: String
    let conversationTitle: String
    let senderName: String
    let preview: String
    let date: Date
    let conversation: ConversationType
}

@MainActor
final class StarredMessagesViewModel: ObservableObject {

    enum State: Equatable {
        case loading
        case loaded([StarredMessageRow])
        case failed(String)
    }

    @Published private(set) var state: State = .loading

    private let loadStarred: LoadStarredMessagesUseCaseProtocol
    private let t: (String) -> String

    init(loadStarred: LoadStarredMessagesUseCaseProtocol, t: @escaping (String) -> String) {
        self.loadStarred = loadStarred
        self.t = t
    }

    func load() async {
        state = .loading
        do {
            let entries = try await loadStarred.execute()
            state = .loaded(entries.map(row))
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    private func row(_ entry: StarredMessage) -> StarredMessageRow {
        let message = entry.message
        return StarredMessageRow(
            id: entry.id,
            conversationTitle: entry.conversationTitle ?? "",
            senderName: message.isSentByMe ? t(ChatTranslationKeys.POLL_VOTER_YOU) : message.senderName,
            preview: preview(of: message),
            date: entry.starredAt ?? message.createdAt,
            // Opening an existing chat only needs its id, as the team inbox does.
            conversation: entry.isGroup
                ? .group(conversationId: entry.conversationId)
                : .direct(phoneNumber: "", conversationId: entry.conversationId)
        )
    }

    private func preview(of message: MessageDataItem) -> String {
        MessagePreviewLabel.text(for: message, t: t)
    }
}
