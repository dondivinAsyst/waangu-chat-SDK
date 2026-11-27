//
//  BusinessInboxRepositoryProtocol.swift
//  FeatureChat
//
//  The business conversations in the local database: the team inbox (rows of type `.businessTeam`,
//  apart from the personal inbox) and the buyer's conversation with a business (type `.business`).
//  The rows are ordinary conversations and messages: the chat list row and the chat room draw them.
//

import Foundation

protocol BusinessInboxRepositoryProtocol: Sendable {

    /// Reads what the server changed since the last read and writes it into the business's scope.
    func refreshConversations(businessId: String) async throws
    /// The business's conversations as list items, built like the personal list's.
    func discussions(businessId: String) async -> [DiscussionChatItem]

    func refreshMessages(businessId: String, conversationId: String) async throws

    /// Saves the reply locally (state `pending`), then sends it for the business. The same
    /// `codeMessage` is used again by a retry, so the server keeps one message.
    func reply(businessId: String, conversationId: String, codeMessage: String, text: String) async throws

    /// Removes the business's rows (access ended, sign-out of the business).
    func purge(businessId: String) async

    /// Marks this user's conversation with a business as such (type `.business`), with the business's
    /// name and logo: the buyer sees the business, never the merchant account. Nothing when the
    /// conversation is not on this device yet.
    func markConversation(_ conversationId: String, writingTo business: BusinessSummary) async
}
