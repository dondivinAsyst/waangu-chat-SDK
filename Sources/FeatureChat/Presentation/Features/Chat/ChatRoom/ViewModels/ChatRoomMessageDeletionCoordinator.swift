//
//  ChatRoomMessageDeletionCoordinator.swift
//  FeatureChat
//

import Foundation

/// Soft-deletes messages locally and cleans up on-disk media.
enum ChatRoomMessageDeletionCoordinator {

    static func delete(
        _ message: MessageDataItem,
        forEveryone: Bool = false,
        messagesUseCases: MessagesUseCasesProtocol
    ) async throws {
        try await messagesUseCases.deleteMessages.execute(
            messageId: message.codeMessage,
            forEveryone: forEveryone
        )
        // Delete for me is final at once. Delete for everyone is not until the
        // server confirms it: the room removes those files on the acknowledgement.
        if !forEveryone {
            ChatRoomMessageMediaCleanup.deleteMediaFiles(for: message)
        }
    }

    static func notifyDiscussionsShouldRefresh() {
        NotificationCenter.default.post(name: .discussionsShouldRefresh, object: nil)
    }

    /// Deletes each message; skips remote notify for unsent/failed (local-only).
    static func deleteBatch(
        _ targets: [MessageDataItem],
        onlyMe _: Bool,
        deleteOne: (MessageDataItem) async throws -> Void,
        notifyRemote: (MessageDataItem) async -> Void
    ) async -> String? {
        for message in targets {
            do {
                try await deleteOne(message)
                // Unsent messages too: their queued send has to be withdrawn.
                await notifyRemote(message)
            } catch {
                #if DEBUG
                print("Error deleting message: \(error)")
                #endif
                return ChatErrorStrings.deleteMessageFailed
            }
        }
        return nil
    }
}

