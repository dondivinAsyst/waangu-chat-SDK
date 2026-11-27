// FeatureChat/Domain/Entities/StarredMessage.swift
//
// MESSENGER-05.7 — one entry of the Starred messages list.

import Foundation

public struct StarredMessage: Identifiable, Equatable {
    public let message: MessageDataItem
    /// The conversation it belongs to, to open it from the list.
    public let conversationId: String
    public let isGroup: Bool
    /// The group's name, or the other person's in a direct chat, when known.
    public let conversationTitle: String?
    public let starredAt: Date?

    public var id: String { message.codeMessage }
}
