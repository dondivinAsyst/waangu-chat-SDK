//
//  ChatOutboxTests.swift
//  WaanguChatSDKTests
//
//  SDK plan, step 1.9 — the outbox adapter and the flush handler, moved from the Waangu app
//  target. They had no tests there.
//

import XCTest
import WaanguCoreKit
import WaanguStorageKit
import WaanguFeatureChat
@testable import WaanguChatSDK

final class ChatOutboxAdapterTests: XCTestCase {

    private func makeOutbox() async -> (DatabaseOutbox<ChatOutboxItem>, any DatabaseRepositoryProtocol) {
        let store = DatabaseAssembly.makeSearchable(
            config: .init(engine: .sqlite, migrationSteps: ChatDatabaseRegistration.migrationSteps))
        await DatabaseAssembly.register(ChatDatabaseRegistration.self, in: store)
        let outbox = DatabaseOutbox<ChatOutboxItem>(database: store, config: .default) { batch in
            batch.map { OutboxFlushResult(localId: $0.id, success: true) }
        }
        return (outbox, store)
    }

    /// The same shape the item factories build their keys from: `<action>:<reference>`.
    private func queued(_ reference: String) -> ChatOutboxItem {
        ChatOutboxItem(actionType: .sendMessage, payload: Data("{}".utf8),
                       idempotencyKey: "\(ChatOutboxItemActionType.sendMessage.rawValue):\(reference)",
                       conversationId: "c", createdAt: Date(), syncStatus: .pending)
    }

    func test_enqueue_putsTheActionInTheOutbox() async throws {
        let (outbox, store) = await makeOutbox()
        let adapter = ChatOutboxAdapter(outbox: outbox)
        let action = queued("ref-\(UUID().uuidString)")

        try await adapter.enqueue(action)

        let stored = try await store.fetchOne(ChatOutboxItem.self, id: action.id)
        XCTAssertEqual(stored?.idempotencyKey, action.idempotencyKey)
        XCTAssertEqual(stored?.syncStatus, .pending)
    }

    func test_anAcknowledgement_settlesTheMatchingAction() async throws {
        let (outbox, store) = await makeOutbox()
        let adapter = ChatOutboxAdapter(outbox: outbox)
        let reference = "ref-\(UUID().uuidString)"
        let action = queued(reference)
        try await adapter.enqueue(action)

        let settled = await adapter.settle(.sendMessage, reference: reference, as: .acknowledged)

        XCTAssertEqual(settled, 1)
        let stored = try await store.fetchOne(ChatOutboxItem.self, id: action.id)
        XCTAssertEqual(stored?.syncStatus, .synced)
    }

    func test_aRefusal_failsTheActionWithTheServersReason() async throws {
        let (outbox, store) = await makeOutbox()
        let adapter = ChatOutboxAdapter(outbox: outbox)
        let reference = "ref-\(UUID().uuidString)"
        let action = queued(reference)
        try await adapter.enqueue(action)

        let settled = await adapter.settle(.sendMessage, reference: reference, as: .rejected(reason: "blocked"))

        XCTAssertEqual(settled, 1)
        let stored = try await store.fetchOne(ChatOutboxItem.self, id: action.id)
        XCTAssertEqual(stored?.syncStatus, .failed)
        XCTAssertEqual(stored?.lastError, "blocked")
    }

    func test_anAcknowledgementForAnotherAction_changesNothing() async throws {
        let (outbox, store) = await makeOutbox()
        let adapter = ChatOutboxAdapter(outbox: outbox)
        let action = queued("ref-\(UUID().uuidString)")
        try await adapter.enqueue(action)

        let settled = await adapter.settle(.deleteMessage, reference: "unrelated-\(UUID().uuidString)", as: .acknowledged)

        XCTAssertEqual(settled, 0)
        let stored = try await store.fetchOne(ChatOutboxItem.self, id: action.id)
        XCTAssertEqual(stored?.syncStatus, .pending)
    }

    func test_pendingOlderThan_listsOnlyOldPendingActions() async throws {
        let (outbox, _) = await makeOutbox()
        let adapter = ChatOutboxAdapter(outbox: outbox)
        let tag = UUID().uuidString
        let old = ChatOutboxItem(actionType: .sendMessage, payload: Data("{}".utf8),
                                 idempotencyKey: "send_message:old-\(tag)", conversationId: "c",
                                 createdAt: Date().addingTimeInterval(-600), syncStatus: .pending)
        let fresh = queued("fresh-\(tag)")
        try await adapter.enqueue(old)
        try await adapter.enqueue(fresh)

        let listed = await adapter.pending(olderThan: 300)

        XCTAssertTrue(listed.contains { $0.id == old.id })
        XCTAssertFalse(listed.contains { $0.id == fresh.id })
    }
}
