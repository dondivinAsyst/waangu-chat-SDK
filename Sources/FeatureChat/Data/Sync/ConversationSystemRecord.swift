import Foundation

/// A record the backend writes into a conversation about the conversation
/// itself — created, contact blocked, messages cleared — rather than a message
/// anyone sent.
///
/// It is never a bubble. The history sync already turned these into
/// checkpoints; realtime, pull events and the inbox summary stored them as
/// messages, and `"SYSTEM"` reads back as text, so "CONVERSATION_CREATED"
/// showed in the thread and in the chat list. Every inbound path asks here.
enum ConversationSystemRecord {

    enum Kind: Equatable {
        /// Housekeeping: the thread starting says nothing worth showing.
        case conversationCreated
        /// Shown as a checkpoint.
        case action(ChatActionType)
        /// A commerce order event: shown as a tappable line, and a signal to read the order again.
        case commerceOrder(CommerceOrderEvent)
        /// A system record this app does not know how to show — dropped rather
        /// than printed raw.
        case unknown
    }

    /// Nil for anything that is not a conversation system record — including
    /// group events and call records, which have their own handling.
    static func kind(of dto: InboundMessageDTO) -> Kind? {
        guard dto.resolvedGroupEvent == nil else { return nil }
        let type = dto.typeMessage.uppercased()
        // The disappearing-messages line may name itself in the type rather
        // than in the content.
        if type == disappearingChangedType { return .action(.disappearingMessagesChanged) }
        // `isMessageSystem` alone is not enough: call records carry it too, and
        // must keep their own bubble.
        let isSystem = type == "SYSTEM"
            || (dto.isMessageSystem == true && MessageModelMapper.mapInboundType(type) == .text)
        guard isSystem else { return nil }
        return kind(content: dto.content)
    }

    /// The system record of a disappearing-messages timer change (contract §3).
    static let disappearingChangedType = "DISAPPEARING_MESSAGES_CHANGED"

    /// `{ actorId, seconds }` of a disappearing-messages change, read from the
    /// record's content: at its top level, or under `payload`, `data` or
    /// `metadata`. Nil for content that is not JSON.
    static func disappearingChange(in content: String) -> (actorId: String?, seconds: Int?)? {
        guard let data = content.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let candidates = [json] + ["payload", "data", "metadata"].compactMap { json[$0] as? [String: Any] }
        for object in candidates where object["seconds"] != nil || object["actorId"] != nil {
            let seconds = (object["seconds"] as? Int) ?? (object["seconds"] as? String).flatMap(Int.init)
            return (object["actorId"] as? String, seconds)
        }
        return nil
    }

    /// What a disappearing-messages checkpoint keeps: the actor's name and the new timer.
    static func disappearingMetadata(content: String, performedByName: String?) -> [String: String]? {
        var metadata: [String: String] = [:]
        if let name = performedByName, !name.isEmpty { metadata["performedByName"] = name }
        if let seconds = disappearingChange(in: content)?.seconds { metadata["seconds"] = String(seconds) }
        return metadata.isEmpty ? nil : metadata
    }

    /// The kind is named in the content, as the history sync reads it.
    static func kind(content: String) -> Kind {
        // First: the event's own text is free, and must not be read for the words below.
        if let event = CommerceOrderEventParser.parse(content) {
            return .commerceOrder(event)
        }
        let content = content.uppercased()
        if content.contains(disappearingChangedType) {
            return .action(.disappearingMessagesChanged)
        }
        if content.contains("CONVERSATION_CREATED") || content.contains("CHAT_CREATED") {
            return .conversationCreated
        }
        if content.contains("CONTACT_UNBLOCKED") || content.contains("USER_UNBLOCKED") {
            return .action(.contactUnblocked)
        }
        if content.contains("CONTACT_BLOCKED") || content.contains("USER_BLOCKED") {
            return .action(.contactBlocked)
        }
        if content.contains("MESSAGES_CLEARED") {
            return .action(.messagesCleared)
        }
        if content.contains("ENCRYPTION_ENABLED") {
            // B61 — announced by the server, but messages travel in clear: the
            // app does not repeat the claim to the user.
            return ChatEncryptionClaim.messagesAreEndToEndEncrypted ? .action(.encryptionEnabled) : .unknown
        }
        return .unknown
    }

    /// The checkpoint to show for a record, if it has one.
    static func checkpoint(
        for dto: InboundMessageDTO,
        kind: Kind,
        conversationId: String
    ) -> ChatActionItem? {
        let name = dto.senderName.trimmingCharacters(in: .whitespacesAndNewlines)
        switch kind {
        case .action(.disappearingMessagesChanged):
            return ChatActionItem(
                id: dto.codeMessage,
                conversationId: conversationId,
                actionType: .disappearingMessagesChanged,
                performedBy: disappearingChange(in: dto.content)?.actorId ?? dto.senderId,
                targetId: nil,
                metadata: disappearingMetadata(content: dto.content, performedByName: name),
                timestamp: Date(timeIntervalSince1970: dto.resolvedTimestamp)
            )
        case .action(let actionType):
            return ChatActionItem(
                id: dto.codeMessage,
                conversationId: conversationId,
                actionType: actionType,
                performedBy: dto.senderId,
                targetId: nil,
                metadata: name.isEmpty ? nil : ["performedByName": name],
                timestamp: Date(timeIntervalSince1970: dto.resolvedTimestamp)
            )
        case .commerceOrder(let event):
            return ChatActionItem(
                id: dto.codeMessage,
                conversationId: conversationId,
                actionType: .commerceOrder,
                performedBy: dto.senderId,
                targetId: event.orderRequestId,
                metadata: commerceMetadata(event),
                timestamp: Date(timeIntervalSince1970: dto.resolvedTimestamp)
            )
        case .conversationCreated, .unknown:
            return nil
        }
    }

    /// What the checkpoint keeps of an event: its text and the order number. The state is not kept:
    /// it is read from tracking (§5).
    static func commerceMetadata(_ event: CommerceOrderEvent) -> [String: String] {
        var metadata = ["text": event.text, "event": event.kind.rawValue]
        if let number = event.orderNumber { metadata["orderNumber"] = number }
        return metadata
    }

    /// A row stored before this rule existed. `.system` in storage is otherwise
    /// only ever a call or a group event, both of which leave their mark in the
    /// content — so this needs no decryption to tell.
    static func isStoredRecord(_ model: MessageModel) -> Bool {
        model.type == .system
            && model.content.groupEventType == nil
            && model.content.callIsVideo == nil
            && model.content.callConnected == nil
    }
}
