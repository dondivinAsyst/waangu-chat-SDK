//
//  BusinessInboxTests.swift
//  FeatureChatTests
//
//  The team inbox in the local database: scoped rows kept out of the personal inbox and drawn through
//  the personal list's own item builder, the "mine" rule, commerce lines, paging by `nextSince`,
//  replies and their retry, and purge. Unit level, against a real local database and scripted remote
//  sources: says nothing about the server.
//

import XCTest
import WaanguCoreKit
import WaanguStorageKit
@testable import WaanguFeatureChat

final class BusinessInboxTests: XCTestCase {

    private let business = "biz-\(UUID().uuidString.lowercased())"
    private let buyer = "buyer-\(UUID().uuidString.lowercased())"
    private let merchant = "merchant-\(UUID().uuidString.lowercased())"

    // MARK: - Fixtures

    private struct Harness {
        let repository: BusinessInboxRepository
        let store: any SearchableDatabaseProtocol
        let inbox: ScriptedInbox
        let commerce: RecordingCommerce
    }

    private func makeHarness() async -> Harness {
        let store = DatabaseAssembly.makeSearchable(
            config: .init(engine: .sqlite, migrationSteps: ChatDatabaseRegistration.migrationSteps))
        await DatabaseAssembly.register(ChatDatabaseRegistration.self, in: store)
        let inbox = ScriptedInbox()
        let commerce = RecordingCommerce()
        let crypto = PassthroughCrypto()
        let repository = BusinessInboxRepository(
            inbox: inbox, commerce: commerce, database: store, fieldCrypto: crypto, logger: QuietLogger(),
            localDiscussions: DiscussionDataSourceFactory.create(store: store, fieldCrypto: crypto))
        return Harness(repository: repository, store: store, inbox: inbox, commerce: commerce)
    }

    private func conversationJSON(id: String, peer: String, title: String = "Alice") -> [String: Any] {
        ["conversationId": id, "conversationType": "DIRECT", "displayTitle": title,
         "peer": ["userId": peer, "displayName": title],
         "lastActivityAt": "2026-11-12T08:00:00Z", "userState": ["unreadCount": 0], "changeType": "CREATED"]
    }

    private func conversationsPage(_ rows: [[String: Any]]) throws -> ConversationSyncResponseDTO {
        let body: [String: Any] = ["success": true, "hasMore": false,
                                   "data": ["serverTime": "2026-11-12T08:00:00Z",
                                            "nextSinceCursor": "2026-11-12T08:00:00Z",
                                            "changedConversations": rows]]
        return try JSONDecoder().decode(ConversationSyncResponseDTO.self,
                                        from: JSONSerialization.data(withJSONObject: body))
    }

    private func textItem(_ code: String, from sender: String, text: String, at: String,
                          timeline: String? = nil, share: String? = nil) -> [String: Any] {
        var message: [String: Any] = [
            "codeMessage": code, "senderId": sender, "content": #"{"text":"\#(text)"}"#,
            "typeMessage": "TEXT", "sentAt": at]
        if let share { message["commerceShare"] = share }
        return ["timelineId": timeline ?? "tl-\(code)", "type": "MESSAGE", "sortKey": 1,
                "occurredAt": at, "itemKey": code, "message": message]
    }

    private func commerceItem(_ code: String, request: String, at: String) -> [String: Any] {
        let content = #"{"text":"Demande confirmée","event":"COMMERCE_ORDER_UPDATED","orderRequestId":"\#(request)"}"#
        return ["timelineId": "tl-\(code)", "type": "MESSAGE", "sortKey": 1, "occurredAt": at, "itemKey": code,
                "message": ["codeMessage": code, "senderId": "system", "content": content,
                            "typeMessage": "SYSTEM", "isMessageSystem": true, "sentAt": at]]
    }

    private func messagesPage(_ items: [[String: Any]], hasMore: Bool = false, nextSince: String? = nil,
                              timestamp: String = "2026-11-12T09:00:00Z") throws -> MessageSyncResponseDTO {
        var data: [String: Any] = ["items": items, "count": items.count, "hasMore": hasMore]
        if let nextSince { data["nextSince"] = nextSince }
        return try JSONDecoder().decode(MessageSyncResponseDTO.self, from: JSONSerialization.data(
            withJSONObject: ["success": true, "data": data, "timestamp": timestamp]))
    }

    private func seedConversation(_ h: Harness, id: String) async throws {
        h.inbox.conversationPages = [try conversationsPage([conversationJSON(id: id, peer: buyer)])]
        try await h.repository.refreshConversations(businessId: business)
    }

    /// What the chat room would read for this conversation: the stored messages, as list items.
    private func roomMessages(_ h: Harness, _ id: String) async throws -> [MessageDataItem] {
        let rows = try await h.store.fetch(
            MessageModel.self,
            query: QuerySpec(filter: FilterSpec("conversation_id == %@", .string(id)),
                             sort: [SortSpec("timestamp", ascending: true)]))
        return rows.map { MessageModelMapper.toDomain($0, fieldCrypto: PassthroughCrypto()) }
    }

    // MARK: - Scope

    func test_aTeamConversation_isStoredInTheBusinessScope_andDrawnAsAListItem() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)

        let list = await h.repository.discussions(businessId: business)
        XCTAssertEqual(list.map(\.conversationId), [id])
        XCTAssertEqual(list.first?.contact?.userName, "Alice", "the buyer's name comes from the peer row")
        let stored = try await h.store.fetchOne(ConversationModel.self, id: id)
        XCTAssertEqual(stored?.businessScopeId, business)
        XCTAssertEqual(stored?.businessPeerId, buyer)
        XCTAssertEqual(stored?.isPersonal, false)
        let other = await h.repository.discussions(businessId: "other-\(UUID().uuidString)")
        XCTAssertTrue(other.isEmpty)
    }

    func test_theBuyer_isWrittenAsThePeerOfTheRow() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)

        let participants = try await h.store.fetch(
            ConversationParticipantModel.self,
            query: QuerySpec(filter: FilterSpec("conversation_id == %@", .string(id))))
        XCTAssertEqual(participants.map(\.userId), [buyer])
    }

    func test_aTeamConversation_isNotInThePersonalInbox() async throws {
        let h = await makeHarness()
        let teamId = "conv-\(UUID().uuidString.lowercased())"
        let personalId = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: teamId)
        try await h.store.save(ConversationModel(
            id: personalId, serverId: personalId, type: .direct, title: "Bob",
            lastMessageAt: Date(), createdAt: Date()))

        let data = DiscussionDataSourceFactory.create(store: h.store, fieldCrypto: PassthroughCrypto())
        let ids = try await data.fetchDiscussions().map(\.id)

        XCTAssertFalse(ids.contains(teamId), "a team row leaked into the personal list")
        XCTAssertTrue(ids.contains(personalId), "the personal row should still be listed")
    }

    func test_aTeamRow_neverOverwritesAPersonalRowOfTheSameId() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await h.store.save(ConversationModel(id: id, serverId: id, type: .direct, title: "Mine",
                                                 lastMessageAt: Date(), createdAt: Date()))
        try await seedConversation(h, id: id)

        let stored = try await h.store.fetchOne(ConversationModel.self, id: id)
        XCTAssertEqual(stored?.title, "Mine")
        XCTAssertNil(stored?.businessScopeId)
    }

    func test_oldRows_readAsPersonal() throws {
        let json = #"{"id":"x","type":"direct","unreadCount":0,"isPinned":false,"isArchived":false,"createdAt":0,"updatedAt":0}"#
        let model = try? JSONDecoder().decode(ConversationModel.self, from: Data(json.utf8))
        if let model { XCTAssertTrue(model.isPersonal) }
        XCTAssertTrue(ConversationModel(type: .direct).isPersonal)
    }

    // MARK: - Messages (what the chat room reads)

    func test_theBuyer_isReceived_anyoneElse_isSent() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        h.inbox.messagePages = [try messagesPage([
            textItem("m1-\(id)", from: buyer, text: "Bonjour", at: "2026-11-12T08:01:00Z"),
            textItem("m2-\(id)", from: merchant, text: "Oui ?", at: "2026-11-12T08:02:00Z")])]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)
        let messages = try await roomMessages(h, id)

        XCTAssertEqual(messages.map(\.message.text), ["Bonjour", "Oui ?"])
        XCTAssertEqual(messages.map(\.direction), [.received, .sent],
                       "the business's own messages are drawn as sent by the room")
    }

    func test_aShareMessage_keepsItsMarker() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        h.inbox.messagePages = [try messagesPage([
            textItem("s1-\(id)", from: merchant, text: "Notre catalogue", at: "2026-11-12T08:01:00Z", share: "STOREFRONT"),
            textItem("s2-\(id)", from: merchant, text: "Ce produit", at: "2026-11-12T08:02:00Z", share: "PRODUCT")])]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)

        let markers = try await roomMessages(h, id).map(\.commerceShare)
        XCTAssertEqual(markers, ["STOREFRONT", "PRODUCT"])
    }

    func test_aCommerceLine_isKeptAsAChatActionNamingItsRequest() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        h.inbox.messagePages = [try messagesPage([
            textItem("t1-\(id)", from: buyer, text: "Je commande", at: "2026-11-12T08:01:00Z"),
            commerceItem("c1-\(id)", request: "req-1", at: "2026-11-12T08:02:00Z")])]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)

        let actions = try await h.store.fetch(
            ChatActionModel.self,
            query: QuerySpec(filter: FilterSpec("conversation_id == %@", .string(id))))
        XCTAssertEqual(actions.map(\.targetId), ["req-1"])
        XCTAssertEqual(actions.first?.actionType, ChatActionType.commerceOrder.rawValue)
        let texts = try await roomMessages(h, id).map(\.message.text)
        XCTAssertEqual(texts, ["Je commande"], "the commerce line is not a text message")
    }

    func test_otherSystemRecords_areNotShown() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        let created: [String: Any] = ["timelineId": "tl-x", "type": "MESSAGE", "sortKey": 1,
                                      "occurredAt": "2026-11-12T08:00:00Z", "itemKey": "x",
                                      "message": ["codeMessage": "x-\(id)", "senderId": "system",
                                                  "content": "CONVERSATION_CREATED", "typeMessage": "SYSTEM",
                                                  "isMessageSystem": true, "sentAt": "2026-11-12T08:00:00Z"]]
        h.inbox.messagePages = [try messagesPage([created])]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)

        let messages = try await roomMessages(h, id)
        XCTAssertTrue(messages.isEmpty)
        let actions = try await h.store.fetch(
            ChatActionModel.self,
            query: QuerySpec(filter: FilterSpec("conversation_id == %@", .string(id))))
        XCTAssertTrue(actions.isEmpty)
    }

    func test_pagedMessages_continueFromNextSince_andDuplicatesAreDropped() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        let first = textItem("a-\(id)", from: buyer, text: "un", at: "2026-11-12T08:01:00Z", timeline: "tl-1")
        h.inbox.messagePages = [
            try messagesPage([first], hasMore: true, nextSince: "2026-11-12T08:00:59.999Z"),
            try messagesPage([first, textItem("b-\(id)", from: buyer, text: "deux", at: "2026-11-12T08:02:00Z",
                                              timeline: "tl-2")])]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)

        XCTAssertEqual(h.inbox.requestedMessagesSince.count, 2)
        XCTAssertNil(h.inbox.requestedMessagesSince[0] ?? nil)
        XCTAssertNotNil(h.inbox.requestedMessagesSince[1] ?? nil)
        let texts = try await roomMessages(h, id).map(\.message.text)
        XCTAssertEqual(texts, ["un", "deux"])
    }

    func test_aPositionThatDoesNotMove_doesNotLoopForever() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        let item = textItem("a-\(id)", from: buyer, text: "un", at: "2026-11-12T08:01:00Z")
        let stuck = try messagesPage([item], hasMore: true, nextSince: "2026-11-12T08:00:00Z")
        h.inbox.messagePages = [stuck, stuck, stuck, stuck]

        try await h.repository.refreshMessages(businessId: business, conversationId: id)

        XCTAssertLessThanOrEqual(h.inbox.requestedMessagesSince.count, 2)
    }

    // MARK: - Reply

    func test_aReply_isStoredAtOnce_thenSent_asTheBusiness() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        let code = "r-\(UUID().uuidString.lowercased())"

        try await h.repository.reply(businessId: business, conversationId: id, codeMessage: code, text: "Bonjour")

        let messages = try await roomMessages(h, id)
        XCTAssertEqual(messages.map(\.message.text), ["Bonjour"])
        XCTAssertEqual(messages.first?.status, .SENT)
        XCTAssertEqual(messages.first?.direction, .sent)
        XCTAssertEqual(h.commerce.replies.map(\.codeMessage), [code])
        XCTAssertEqual(h.commerce.replies.map(\.content), ["Bonjour"])
    }

    func test_aFailedReply_staysFailed_andTheRetryUsesTheSameCodeMessage() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        h.commerce.failures = [BusinessError.network(maybeDelivered: true)]
        let code = "r-\(UUID().uuidString.lowercased())"

        do {
            try await h.repository.reply(businessId: business, conversationId: id, codeMessage: code, text: "Salut")
            XCTFail("the reply should have failed")
        } catch {}
        let failed = try await roomMessages(h, id)
        XCTAssertEqual(failed.first?.status, .FAILED)

        try await h.repository.reply(businessId: business, conversationId: id, codeMessage: code, text: "Salut")

        let sent = try await roomMessages(h, id)
        XCTAssertEqual(sent.count, 1, "the retry must not add a second message")
        XCTAssertEqual(sent.first?.status, .SENT)
        XCTAssertEqual(h.commerce.replies.map(\.codeMessage), [code, code])
    }

    // MARK: - Purge

    func test_purge_removesTheScopeAndItsMessages() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        try await h.repository.reply(businessId: business, conversationId: id,
                                     codeMessage: "p-\(UUID().uuidString.lowercased())", text: "Hello")

        await h.repository.purge(businessId: business)

        let list = await h.repository.discussions(businessId: business)
        XCTAssertTrue(list.isEmpty)
        let messages = try await roomMessages(h, id)
        XCTAssertTrue(messages.isEmpty)
    }

    // MARK: - Registry (what the room asks)

    func test_theRegistry_knowsOnlyTheConversationsOpenedFromTheInbox() {
        let registry = TeamConversationRegistry()
        let summary = BusinessSummary(id: business, displayName: "Shop", role: .staff)
        registry.register(conversationId: "c1", business: summary)
        XCTAssertTrue(registry.contains("c1"))
        XCTAssertFalse(registry.contains("c2"))
        registry.removeAll(of: business)
        XCTAssertFalse(registry.contains("c1"))
    }

    // MARK: - Access (use case)

    func test_aCatalogManager_isRefusedBeforeAnyCall() async {
        let h = await makeHarness()
        let useCases = BusinessInboxUseCases(repository: h.repository)
        let summary = BusinessSummary(id: business, displayName: "Shop", role: BusinessRole(rawValue: "CATALOG_MANAGER"))

        do {
            _ = try await useCases.discussions(business: summary)
            XCTFail("a catalog manager read the team inbox")
        } catch {
            XCTAssertEqual(error as? BusinessError, .forbidden)
        }
        XCTAssertEqual(h.inbox.conversationRequests, 0)
        let cached = await useCases.cachedDiscussions(business: summary)
        XCTAssertTrue(cached.isEmpty)
    }

    func test_aForbiddenRead_purgesTheLocalRows() async throws {
        let h = await makeHarness()
        let id = "conv-\(UUID().uuidString.lowercased())"
        try await seedConversation(h, id: id)
        h.inbox.conversationFailure = BusinessError.forbidden
        let useCases = BusinessInboxUseCases(repository: h.repository)
        let summary = BusinessSummary(id: business, displayName: "Shop", role: .staff)

        do {
            _ = try await useCases.discussions(business: summary)
            XCTFail("no refusal")
        } catch {
            XCTAssertEqual(error as? BusinessError, .forbidden)
        }

        let left = await h.repository.discussions(businessId: business)
        XCTAssertTrue(left.isEmpty)
    }

    func test_anEmptyReply_isRefusedBeforeAnyCall() async {
        let h = await makeHarness()
        let useCases = BusinessInboxUseCases(repository: h.repository)
        let summary = BusinessSummary(id: business, displayName: "Shop", role: .staff)
        do {
            try await useCases.reply(business: summary, conversationId: "c", text: "   ")
            XCTFail("sent an empty reply")
        } catch {
            XCTAssertEqual(error as? BusinessError, .invalidInput(field: "text"))
        }
        XCTAssertTrue(h.commerce.replies.isEmpty)
    }
}

// MARK: - Fakes

private final class ScriptedInbox: RemoteBusinessInboxDataSourceProtocol, @unchecked Sendable {
    private let lock = NSLock()
    var conversationPages: [ConversationSyncResponseDTO] = []
    var messagePages: [MessageSyncResponseDTO] = []
    var conversationFailure: Error?
    private(set) var conversationRequests = 0
    private(set) var requestedMessagesSince: [Date?] = []

    func syncConversations(businessId: String, since: Date?, limit: Int, cursor: String?) async throws
        -> ConversationSyncResponseDTO {
        try lock.withLock {
            conversationRequests += 1
            if let conversationFailure { throw conversationFailure }
            guard !conversationPages.isEmpty else { throw BusinessError.unavailable }
            return conversationPages.removeFirst()
        }
    }

    func syncMessages(businessId: String, conversationId: String, since: Date?, limit: Int) async throws
        -> MessageSyncResponseDTO {
        try lock.withLock {
            requestedMessagesSince.append(since)
            guard !messagePages.isEmpty else { throw BusinessError.unavailable }
            return messagePages.removeFirst()
        }
    }
}

/// Records the replies; every other call is out of scope for these tests.
private final class RecordingCommerce: RemoteConversationCommerceDataSourceProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private(set) var replies: [BusinessReplyRequest] = []
    var failures: [Error] = []

    func replyAsBusiness(businessId: String, conversationId: String, _ request: BusinessReplyRequest) async throws {
        try lock.withLock {
            replies.append(request)
            if !failures.isEmpty { throw failures.removeFirst() }
        }
    }

    func shareProduct(conversationId: String, _ request: ShareProductRequest) async throws { throw BusinessError.unavailable }
    func shareStorefront(conversationId: String, _ request: ShareStorefrontRequest) async throws { throw BusinessError.unavailable }
    func sharedProduct(conversationId: String, codeMessage: String) async throws -> SharedProductDTO { throw BusinessError.unavailable }
    func createCart(conversationId: String, _ request: CreateCartRequest) async throws -> OrderRequestDTO { throw BusinessError.unavailable }
    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequestDTO? { nil }
    func cart(conversationId: String, cartId: String) async throws -> OrderRequestDTO { throw BusinessError.unavailable }
    func updateCartItems(conversationId: String, cartId: String, _ request: UpdateCartItemsRequest) async throws
        -> OrderRequestDTO { throw BusinessError.unavailable }
    func submitCart(conversationId: String, cartId: String, _ request: ExpectedVersionRequest) async throws
        -> OrderRequestDTO { throw BusinessError.unavailable }
    func order(conversationId: String, requestId: String) async throws -> OrderRequestDTO { throw BusinessError.unavailable }
    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequestDTO { throw BusinessError.unavailable }
    func conversationBusinesses(conversationId: String) async throws -> ConversationBusinessesDTO { throw BusinessError.unavailable }
    func writeToBusiness(businessId: String) async throws -> BusinessConversationDTO { throw BusinessError.unavailable }
    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequestDTO] { [] }
    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequestDTO] { [] }
    func decide(conversationId: String, requestId: String, _ request: MerchantDecisionRequest) async throws
        -> OrderRequestDTO { throw BusinessError.unavailable }
    func checkout(conversationId: String, requestId: String, _ request: CheckoutRequest) async throws -> CheckoutDTO {
        throw BusinessError.unavailable
    }
    func checkoutStatus(conversationId: String, requestId: String) async throws -> CheckoutDTO { throw BusinessError.unavailable }
    func payment(conversationId: String, requestId: String, _ request: PaymentMethodRequest) async throws
        -> PaymentIntentDTO { throw BusinessError.unavailable }
    func tracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO { throw BusinessError.unavailable }
    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTrackingDTO {
        throw BusinessError.unavailable
    }
    func commerceStatistics(businessId: String, locationId: String, from: String, to: String) async throws
        -> CommerceStatisticsDTO { throw BusinessError.unavailable }
}

private struct QuietLogger: AppLoggerProtocol {
    func log(_ message: String, level: LogLevel, file: String, function: String, line: Int) async {}
    func addObserver(_ observer: any LogObserverProtocol) async {}
    func removeAllObservers() async {}
    var minLevel: LogLevel { get async { .debug } }
}

private struct PassthroughCrypto: FieldEncryptionServiceProtocol {
    func encrypt(_ value: String) -> String { value }
    func decrypt(_ value: String) -> String { value }
    func encryptOptional(_ value: String?) -> String? { value }
    func decryptOptional(_ value: String?) -> String? { value }
    func encryptData(_ data: Data) -> Data { data }
    func decryptData(_ data: Data) -> Data { data }
}
