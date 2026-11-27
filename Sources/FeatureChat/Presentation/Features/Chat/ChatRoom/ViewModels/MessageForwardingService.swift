//
//  MessageForwardingService.swift
//  FeatureChat
//

import Foundation
import UIKit
import WaanguCoreKit

/// Sends messages on to somewhere else.
///
/// Forwarding is the same work wherever it starts — rebuild each message as a
/// payload, re-read its media off disk, send it to the target — and only the
/// room it starts from differs. Extracted for the same reason
/// `ConversationMessageComposer` was: a channel post is forwarded exactly like a
/// chat message, and neither room should own the other's copy.
@MainActor
final class MessageForwardingService {

    private let sendMessage: SendMessageUseCaseProtocol
    /// The server's forward (MESSENGER-05.4): it checks the sender can read the
    /// original and records its file in the target conversation, so the
    /// target's members may download it. `nil` keeps the copy-and-send path.
    private let forwardOnServer: ForwardMessagesUseCaseProtocol?

    /// Media is re-read from the chat disk cache, which is where every room's
    /// attachments already live.
    private let mediaAccess = ChatRoomMessageForwarder.MediaAccess(
        cachedImage: { DiskMediaManager.shared.loadImageFromDisk(fileName: $0, pathName: .CHAT) },
        cachedMediaURL: { DiskMediaManager.shared.loadVideoFromDisk(fileName: $0, pathName: .CHAT) }
    )

    init(sendMessage: SendMessageUseCaseProtocol,
         forwardOnServer: ForwardMessagesUseCaseProtocol? = nil) {
        self.sendMessage = sendMessage
        self.forwardOnServer = forwardOnServer
    }

    /// Forwards to one target, with an optional note of the sender's own.
    ///
    /// The note is sent as a plain message, not a forward: it is the sender's
    /// words, so it must not carry the "Forwarded" label.
    /// - Returns: the `codeMessage` of each forward the server made, to wait
    ///   for its answer; empty when everything was copied and sent.
    @discardableResult
    func forward(
        _ messages: [MessageDataItem],
        to target: ForwardTarget,
        caption: String?,
        from sourceConversationId: String? = nil
    ) async -> [String] {
        guard let conversationId = target.conversationId, !conversationId.isEmpty,
              let receiver = target.receiver
        else { return [] }
        var serverForwards: [String] = []

        let kind: ConversationKind = target.isGroup ? .group : .direct

        // The server forwards what it holds, into a conversation it knows — a
        // contact target's conversation is only made by its first message.
        // Everything else, and anything the server forward could not take, is
        // copied and sent as before.
        var toCopy = messages
        if let forwardOnServer,
           let source = sourceConversationId, !source.isEmpty,
           case .discussion = target.kind {
            let held = messages.filter(Self.isHeldByServer)
            do {
                serverForwards = try await forwardOnServer.execute(messageIds: held.map(\.codeMessage),
                                                                   from: source, to: [conversationId])
                let forwarded = Set(held.map(\.codeMessage))
                toCopy = messages.filter { !forwarded.contains($0.codeMessage) }
            } catch {
                debugLog("[Forward] server forward refused, copying instead: \(error)")
            }
        }

        for payload in ChatRoomMessageForwarder.payloads(for: toCopy, mediaAccess: mediaAccess) {
            _ = await sendMessage.execute(
                SendMessageRequest(
                    content: payload.content,
                    type: payload.type,
                    conversationId: conversationId,
                    receiver: receiver,
                    kind: kind,
                    recipientId: receiver.userId,
                    messageCode: payload.code,
                    forwarded: true
                )
            )
        }

        if let caption, !caption.isEmpty {
            _ = await sendMessage.execute(
                SendMessageRequest(
                    content: MessageContent(text: caption),
                    type: .TEXT,
                    conversationId: conversationId,
                    receiver: receiver,
                    kind: kind,
                    recipientId: receiver.userId
                )
            )
        }
        return serverForwards
    }

    private static func isHeldByServer(_ message: MessageDataItem) -> Bool {
        !message.isDeleted && message.status != .PENDING && message.status != .FAILED
    }

    /// Forwards to several targets at once.
    @discardableResult
    func forward(
        _ messages: [MessageDataItem],
        to targets: [ForwardTarget],
        caption: String?,
        from sourceConversationId: String? = nil
    ) async -> [String] {
        var serverForwards: [String] = []
        for target in targets where !target.isStatus {
            serverForwards += await forward(messages, to: target, caption: caption, from: sourceConversationId)
        }
        return serverForwards
    }
}
