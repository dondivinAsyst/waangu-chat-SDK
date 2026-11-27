//
//  ConversationSyncCoalescer.swift
//  FeatureChat
//
//  MESSENGER-16.4 — what a group read receipt triggers.
//

import Foundation

/// Runs one `feed/sync` of a conversation after a burst of events for it.
///
/// A group read receipt names the reader but not whether everyone has read the
/// message: `readByAll` only comes from Projection reads. Each receipt asks for
/// a sync of its conversation; receipts arriving while one is pending add
/// nothing, since that sync reads them all.
///
/// Same shape as `LiveEventRecovery`, keyed by conversation. The wait also gives
/// Projection time to record the read before it is asked for it.
actor ConversationSyncCoalescer {

    private let delayNanoseconds: UInt64
    private let sync: @Sendable (_ conversationId: String) async -> Void
    private var pending: [String: Task<Void, Never>] = [:]

    init(delayNanoseconds: UInt64 = 3_000_000_000,
         sync: @escaping @Sendable (_ conversationId: String) async -> Void) {
        self.delayNanoseconds = delayNanoseconds
        self.sync = sync
    }

    /// `true` when this call scheduled the sync, `false` when one was already pending.
    @discardableResult
    func schedule(conversationId: String) -> Bool {
        guard !conversationId.isEmpty, pending[conversationId] == nil else { return false }
        pending[conversationId] = Task {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            if !Task.isCancelled {
                await sync(conversationId)
            }
            self.finish(conversationId)
        }
        return true
    }

    private func finish(_ conversationId: String) {
        pending[conversationId] = nil
    }

    /// Waits for every pending sync. Used by tests.
    func waitUntilIdle() async {
        for task in pending.values { await task.value }
    }
}
