//
//  GroupReadAggregateTests.swift
//  FeatureChatTests
//
//  MESSENGER-16.4 — in a group, two blue ticks mean every member read the
//  message, not the first one. MESSENGER-07.5 — a voice note carries its
//  duration, and only a voice or audio message does.
//

import XCTest
import WaanguCoreKit
import WaanguStorageKit
@testable import WaanguFeatureChat

final class GroupReadAggregateTests: XCTestCase {

    private let me = "me"
    private let serverTime = Date(timeIntervalSince1970: 1_791_000_000)

    // MARK: Pure rules

    func test_readerId_isReadBy_withUserIdAccepted() {
        XCTAssertEqual(GroupReadAggregate.readerId(in: ["readBy": "a", "userId": "b"]), "a")
        XCTAssertEqual(GroupReadAggregate.readerId(in: ["userId": "b"]), "b")
        XCTAssertNil(GroupReadAggregate.readerId(in: ["readBy": "  "]))
    }

    func test_syncedGroupStatus_followsTheAggregate_notTheStatus() {
        XCTAssertEqual(GroupReadAggregate.syncedOwnStatus(isGroup: true, serverStatus: "READ",
                                                          readByAll: false, deliveredToAll: true), .delivered)
        XCTAssertEqual(GroupReadAggregate.syncedOwnStatus(isGroup: true, serverStatus: "READ",
                                                          readByAll: true, deliveredToAll: true), .read)
        XCTAssertNil(GroupReadAggregate.syncedOwnStatus(isGroup: true, serverStatus: "READ",
                                                        readByAll: nil, deliveredToAll: nil))
        XCTAssertEqual(GroupReadAggregate.syncedOwnStatus(isGroup: false, serverStatus: "READ",
                                                          readByAll: nil, deliveredToAll: nil), .read)
    }

    func test_reconciled_neverMovesBack_exceptAGroupBlueTheServerDenies() {
        XCTAssertEqual(GroupReadAggregate.reconciled(local: .read, synced: .delivered, isGroup: false, readByAll: nil), .read)
        XCTAssertEqual(GroupReadAggregate.reconciled(local: .read, synced: .delivered, isGroup: true, readByAll: false), .delivered)
        XCTAssertEqual(GroupReadAggregate.reconciled(local: .sent, synced: .read, isGroup: true, readByAll: true), .read)
    }

    // MARK: Live read receipt

    /// The receipt never says whether everyone has read: two grey ticks, and
    /// the conversation is re-read from Projection, whose copy decides.
    func test_groupReadReceipt_staysGrey_andAsksForASyncOfItsConversation() async throws {
        let (store, message) = try await seedGroup(members: ["a", "b"])
        let synced = SyncedConversations()

        let stored = try await read(message, by: "a", in: store, onGroupRead: { await synced.add($0) })

        XCTAssertEqual(stored.deliveryStatus, .delivered)
        let asked = await synced.ids
        XCTAssertEqual(asked, [message.conversationId])
        let readers = try await store.fetch(ReadReceiptModel.self,
                                            query: QuerySpec(filter: FilterSpec("message_id == %@", .string(message.id))))
        XCTAssertEqual(readers.map(\.userId), ["a"])
        XCTAssertNotNil(readers.first?.readAt)
    }

    func test_directReadReceipt_turnsBlue_withoutASync() async throws {
        let store = await Self.makeStore()
        let conversation = ConversationModel(id: "conv-\(UUID().uuidString.lowercased())", type: .direct)
        try await store.save(conversation)
        let message = MessageModel(conversationId: conversation.id, senderId: me, senderName: "Me",
                                   timestamp: serverTime, deliveryStatus: .sent)
        try await store.save(message)
        let synced = SyncedConversations()

        let stored = try await read(message, by: "a", in: store, onGroupRead: { await synced.add($0) })

        XCTAssertEqual(stored.deliveryStatus, .read)
        let asked = await synced.ids
        XCTAssertTrue(asked.isEmpty)
    }

    func test_aBurstOfReceipts_isOneSyncPerConversation() async {
        let synced = SyncedConversations()
        let coalescer = ConversationSyncCoalescer(delayNanoseconds: 10_000_000) { await synced.add($0) }

        let first = await coalescer.schedule(conversationId: "c1")
        let second = await coalescer.schedule(conversationId: "c1")
        let other = await coalescer.schedule(conversationId: "c2")
        await coalescer.waitUntilIdle()

        XCTAssertTrue(first)
        XCTAssertFalse(second)
        XCTAssertTrue(other)
        let asked = await synced.ids
        XCTAssertEqual(asked.sorted(), ["c1", "c2"])
    }

    // MARK: Voice note duration

    func test_mediaDuration_onlyOnVoiceAndAudio() {
        var content = WaanguFeatureChat.MessageContent(text: "")
        content.audioDuration = 4.2

        var voice = MessageDataItem(codeMessage: "v", message: content, createdAt: serverTime)
        voice.typeMessage = .VOICE
        XCTAssertEqual(OutboundMessageDTOBuilder.mediaDurationMs(of: voice), 4_200)

        var text = MessageDataItem(codeMessage: "t", message: content, createdAt: serverTime)
        text.typeMessage = .TEXT
        XCTAssertNil(OutboundMessageDTOBuilder.mediaDurationMs(of: text))
    }

    // MARK: Helpers

    private func seedGroup(members: [String]) async throws -> (any DatabaseRepositoryProtocol, MessageModel) {
        let store = await Self.makeStore()
        let conversation = ConversationModel(id: "conv-\(UUID().uuidString.lowercased())", type: .group)
        try await store.save(conversation)
        for userId in [me] + members {
            try await store.save(ConversationParticipantModel(conversationId: conversation.id, userId: userId,
                                                              phone: "", displayName: userId))
        }
        let message = MessageModel(conversationId: conversation.id, senderId: me, senderName: "Me",
                                   timestamp: serverTime, deliveryStatus: .sent)
        try await store.save(message)
        return (store, message)
    }

    private func read(
        _ message: MessageModel,
        by readerId: String,
        in store: any DatabaseRepositoryProtocol,
        onGroupRead: (@Sendable (String) async -> Void)? = nil
    ) async throws -> MessageModel {
        let payload: [String: Any] = ["codeMessage": message.id, "conversationId": message.conversationId,
                                      "readBy": readerId]
        let event = ChatSyncEventDTO(type: "read_receipt", referenceId: message.id,
                                     conversationId: message.conversationId,
                                     payload: AnyCodablePayload(rawData: try JSONSerialization.data(withJSONObject: payload)),
                                     at: serverTime.timeIntervalSince1970)
        let me = self.me
        await ChatSyncDelegate(fieldCrypto: PassthroughFieldCrypto(), currentUserId: { me },
                               onGroupReadReceipt: onGroupRead)
            .processEvent(event, database: store)
        let row = try await store.fetchOne(MessageModel.self, id: message.id)
        return try XCTUnwrap(row)
    }

    private static func makeStore() async -> any DatabaseRepositoryProtocol {
        let store = DatabaseAssembly.makeSearchable(
            config: .init(engine: .sqlite, migrationSteps: ChatDatabaseRegistration.migrationSteps))
        await DatabaseAssembly.register(ChatDatabaseRegistration.self, in: store)
        return store
    }
}

private actor SyncedConversations {
    private(set) var ids: [String] = []
    func add(_ id: String) { ids.append(id) }
}

private struct PassthroughFieldCrypto: FieldEncryptionServiceProtocol {
    func encrypt(_ value: String) -> String { value }
    func decrypt(_ value: String) -> String { value }
    func encryptOptional(_ value: String?) -> String? { value }
    func decryptOptional(_ value: String?) -> String? { value }
    func encryptData(_ data: Data) -> Data { data }
    func decryptData(_ data: Data) -> Data { data }
}
