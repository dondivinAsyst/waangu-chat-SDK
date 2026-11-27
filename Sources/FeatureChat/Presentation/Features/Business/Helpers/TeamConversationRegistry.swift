//
//  TeamConversationRegistry.swift
//  FeatureChat
//
//  Which open conversations belong to a business's team inbox. The chat room asks it, so the same
//  room can answer for the business instead of for the signed-in user.
//

import Foundation

final class TeamConversationRegistry: @unchecked Sendable {

    private let lock = NSLock()
    private var businesses: [String: BusinessSummary] = [:]

    /// Remembers that this conversation is read through `business`'s team inbox.
    func register(conversationId: String, business: BusinessSummary) {
        lock.withLock { businesses[conversationId] = business }
    }

    func business(forConversation id: String) -> BusinessSummary? {
        lock.withLock { businesses[id] }
    }

    func contains(_ id: String) -> Bool { business(forConversation: id) != nil }

    /// Forgets a business's conversations (access ended).
    func removeAll(of businessId: String) {
        lock.withLock { businesses = businesses.filter { $0.value.id != businessId } }
    }
}
