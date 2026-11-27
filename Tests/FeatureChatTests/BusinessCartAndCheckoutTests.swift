//
//  BusinessCartAndCheckoutTests.swift
//  FeatureChatTests
//
//  Cart writes sent as full lists with the version, the idempotent cart creation, and the checkout
//  retry that asks Commerce before sending again. Unit level, against a fake repository: says
//  nothing about what Ecommerce Lite does with a repeated checkout (17.13).
//

import XCTest
@testable import WaanguFeatureChat

/// Records what the use cases ask of the repository and answers from scripts.
private final class FakeCommerceRepository: ConversationCommerceRepositoryProtocol, @unchecked Sendable {

    private let lock = NSLock()

    var draft: OrderRequest?
    var createResults: [Result<OrderRequest, BusinessError>] = []
    var updateResult: Result<OrderRequest, BusinessError> = .failure(.unavailable)
    var checkoutResults: [Result<OrderCheckout, BusinessError>] = []
    var checkoutStatusResult: Result<OrderCheckout, BusinessError> = .failure(.unavailable)

    private(set) var createdRequestIds: [String] = []
    private(set) var updates: [(version: Int, items: [CartLineInput])] = []
    private(set) var checkouts: [(currency: String, maxTotal: String)] = []
    private(set) var checkoutStatusReads = 0

    private func take<T>(_ list: inout [Result<T, BusinessError>]) throws -> T {
        try lock.withLock { () -> Result<T, BusinessError> in
            list.isEmpty ? .failure(.unavailable) : list.removeFirst()
        }.get()
    }

    func shareProduct(conversationId: String, businessId: String, locationId: String, provider: String,
                      productRef: String, codeMessage: String) async throws { throw BusinessError.unavailable }
    func shareStorefront(conversationId: String, businessId: String, locationId: String, provider: String,
                         codeMessage: String, text: String) async throws { throw BusinessError.unavailable }
    func sharedCard(conversationId: String, codeMessage: String) async throws -> SharedCard {
        throw BusinessError.unavailable
    }

    func createCart(conversationId: String, sharedMessageId: String, clientRequestId: String) async throws -> OrderRequest {
        lock.withLock { createdRequestIds.append(clientRequestId) }
        return try take(&createResults)
    }
    func draftCart(conversationId: String, sharedMessageId: String) async throws -> OrderRequest? { draft }
    func cart(conversationId: String, cartId: String) async throws -> OrderRequest { throw BusinessError.unavailable }
    func updateCartItems(conversationId: String, cartId: String, expectedVersion: Int,
                         items: [CartLineInput]) async throws -> OrderRequest {
        lock.withLock { updates.append((expectedVersion, items)) }
        return try updateResult.get()
    }
    func submitCart(conversationId: String, cartId: String, expectedVersion: Int) async throws -> OrderRequest {
        throw BusinessError.unavailable
    }

    func order(conversationId: String, requestId: String) async throws -> OrderRequest { throw BusinessError.unavailable }
    func merchantOrder(conversationId: String, requestId: String) async throws -> OrderRequest {
        throw BusinessError.unavailable
    }
    func businessIds(conversationId: String) async throws -> [String] { [] }
    func conversationId(withBusiness businessId: String) async throws -> String { throw BusinessError.unavailable }
    func orders(conversationId: String, limit: Int, offset: Int) async throws -> [OrderRequest] { [] }
    func merchantOrders(conversationId: String, businessId: String, locationId: String,
                        limit: Int, offset: Int) async throws -> [OrderRequest] { [] }
    func decide(conversationId: String, requestId: String, expectedVersion: Int,
                decision: MerchantDecision) async throws -> OrderRequest { throw BusinessError.unavailable }

    func checkout(conversationId: String, requestId: String, currency: String, maxTotal: String) async throws -> OrderCheckout {
        lock.withLock { checkouts.append((currency, maxTotal)) }
        return try take(&checkoutResults)
    }
    func checkoutStatus(conversationId: String, requestId: String) async throws -> OrderCheckout {
        lock.withLock { checkoutStatusReads += 1 }
        return try checkoutStatusResult.get()
    }
    func choosePayment(conversationId: String, requestId: String, method: PaymentMethod) async throws -> PaymentIntent {
        throw BusinessError.unavailable
    }
    func tracking(conversationId: String, requestId: String) async throws -> OrderTracking { throw BusinessError.unavailable }
    func merchantTracking(conversationId: String, requestId: String) async throws -> OrderTracking {
        throw BusinessError.unavailable
    }
    func commerceStatistics(businessId: String, locationId: String, from: String, to: String) async throws -> CommerceStatistics {
        throw BusinessError.unavailable
    }
}

final class BusinessCartAndCheckoutTests: XCTestCase {

    private let conversation = "conv-\(UUID().uuidString)"

    private func cart(id: String = "cart", status: OrderRequestStatus = .draft, version: Int = 1,
                      lines: [OrderRequestLine] = []) -> OrderRequest {
        OrderRequest(id: id, status: status, version: version, lines: lines)
    }

    // MARK: - Cart writes

    func test_cartWrite_sendsTheFullList_withTheVersionItWasRead() async throws {
        let repo = FakeCommerceRepository()
        repo.updateResult = .success(cart(version: 4))
        let useCases = BusinessCartUseCases(repository: repo)

        let items = [CartLineInput(productRef: "a", quantity: 2), CartLineInput(productRef: "b", quantity: 1)]
        _ = try await useCases.setItems(conversationId: conversation, request: cart(version: 3), items: items)

        XCTAssertEqual(repo.updates.count, 1)
        XCTAssertEqual(repo.updates.first?.version, 3)
        XCTAssertEqual(repo.updates.first?.items, items)
    }

    func test_invalidLists_areRefusedBeforeAnyCall() async {
        let repo = FakeCommerceRepository()
        let useCases = BusinessCartUseCases(repository: repo)
        let tooMany = (0..<21).map { CartLineInput(productRef: "p\($0)", quantity: 1) }
        let lists: [[CartLineInput]] = [
            [CartLineInput(productRef: "a", quantity: 0)],
            [CartLineInput(productRef: "a", quantity: 1000)],
            [CartLineInput(productRef: "a", quantity: 1), CartLineInput(productRef: "a", quantity: 2)],
            tooMany,
        ]
        for items in lists {
            do {
                _ = try await useCases.setItems(conversationId: conversation, request: cart(), items: items)
                XCTFail("accepted \(items.count) lines")
            } catch {
                XCTAssertEqual(error as? BusinessError, .invalidInput(field: "cartItems"))
            }
        }
        XCTAssertTrue(repo.updates.isEmpty)
    }

    func test_anEmptyList_isValid_itEmptiesTheDraft() async throws {
        let repo = FakeCommerceRepository()
        repo.updateResult = .success(cart(version: 2))
        _ = try await BusinessCartUseCases(repository: repo)
            .setItems(conversationId: conversation, request: cart(), items: [])
        XCTAssertEqual(repo.updates.count, 1)
    }

    func test_aSubmittedRequest_isNotEdited() async {
        let repo = FakeCommerceRepository()
        do {
            _ = try await BusinessCartUseCases(repository: repo).setItems(
                conversationId: conversation, request: cart(status: .submitted),
                items: [CartLineInput(productRef: "a", quantity: 1)])
            XCTFail("edited a submitted request")
        } catch {
            XCTAssertEqual(error as? BusinessError, .invalidInput(field: "cartState"))
        }
    }

    func test_versionConflict_reachesTheCaller_andNothingIsReapplied() async {
        let repo = FakeCommerceRepository()
        repo.updateResult = .failure(.versionConflict)
        do {
            _ = try await BusinessCartUseCases(repository: repo).setItems(
                conversationId: conversation, request: cart(version: 1),
                items: [CartLineInput(productRef: "a", quantity: 1)])
            XCTFail("no conflict")
        } catch {
            XCTAssertEqual(error as? BusinessError, .versionConflict)
        }
        XCTAssertEqual(repo.updates.count, 1)   // not sent again behind the user's back
    }

    func test_anEmptyCart_isNotSubmitted() async {
        let repo = FakeCommerceRepository()
        do {
            _ = try await BusinessCartUseCases(repository: repo).submit(conversationId: conversation, request: cart())
            XCTFail("submitted an empty cart")
        } catch {
            XCTAssertEqual(error as? BusinessError, .invalidInput(field: "cartState"))
        }
    }

    // MARK: - Cart creation: one `clientRequestId` per attempt that may have reached the server

    func test_anExistingDraft_isReused_noCartIsCreated() async throws {
        let repo = FakeCommerceRepository()
        repo.draft = cart(id: "draft-1")
        let opened = try await BusinessCartUseCases(repository: repo)
            .openCart(conversationId: conversation, sharedMessageId: "share-1")
        XCTAssertEqual(opened.id, "draft-1")
        XCTAssertTrue(repo.createdRequestIds.isEmpty)
    }

    func test_aRetryAfterALostAnswer_reusesTheSameClientRequestId() async throws {
        let repo = FakeCommerceRepository()
        repo.createResults = [.failure(.network(maybeDelivered: true)), .success(cart(id: "created"))]
        let useCases = BusinessCartUseCases(repository: repo)

        do {
            _ = try await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")
            XCTFail("no failure")
        } catch {
            XCTAssertEqual(error as? BusinessError, .network(maybeDelivered: true))
        }
        let opened = try await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")

        XCTAssertEqual(opened.id, "created")
        XCTAssertEqual(repo.createdRequestIds.count, 2)
        XCTAssertEqual(repo.createdRequestIds[0], repo.createdRequestIds[1])
    }

    func test_aRefusal_isFinal_theNextAttemptGetsANewId() async throws {
        let repo = FakeCommerceRepository()
        repo.createResults = [.failure(.refused(code: "CHAT_COMMERCE_004", message: nil)), .success(cart())]
        let useCases = BusinessCartUseCases(repository: repo)

        _ = try? await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")
        _ = try await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")

        XCTAssertEqual(repo.createdRequestIds.count, 2)
        XCTAssertNotEqual(repo.createdRequestIds[0], repo.createdRequestIds[1])
    }

    func test_aConfirmedCreation_dropsTheId() async throws {
        let repo = FakeCommerceRepository()
        repo.createResults = [.success(cart(id: "one")), .success(cart(id: "two"))]
        let useCases = BusinessCartUseCases(repository: repo)

        _ = try await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")
        _ = try await useCases.openCart(conversationId: conversation, sharedMessageId: "share-1")

        XCTAssertNotEqual(repo.createdRequestIds[0], repo.createdRequestIds[1])
    }

    // MARK: - Checkout

    func test_onlyAConfirmedRequest_isCheckedOut() async {
        let repo = FakeCommerceRepository()
        do {
            _ = try await BusinessCheckoutUseCases(repository: repo).checkout(
                conversationId: conversation, request: cart(status: .submitted), currency: "BIF", maxTotal: "30000")
            XCTFail("checked out a request that is not confirmed")
        } catch {
            XCTAssertEqual(error as? BusinessError, .invalidInput(field: "requestState"))
        }
        XCTAssertTrue(repo.checkouts.isEmpty)
    }

    func test_aLostAnswer_asksCommerceFirst_andDoesNotSendAgainWhenTheOrderExists() async throws {
        let repo = FakeCommerceRepository()
        repo.checkoutResults = [.failure(.network(maybeDelivered: true))]
        repo.checkoutStatusResult = .success(OrderCheckout(requestRef: "r", orderNumber: "N-1"))

        let result = try await BusinessCheckoutUseCases(repository: repo).checkout(
            conversationId: conversation, request: cart(id: "r", status: .confirmed), currency: "bif", maxTotal: "30000")

        XCTAssertEqual(result.orderNumber, "N-1")
        XCTAssertEqual(repo.checkouts.count, 1)          // one POST only
        XCTAssertEqual(repo.checkoutStatusReads, 1)
    }

    func test_aLostAnswer_withNoOrderFound_sendsTheSameBodyOnce() async throws {
        let repo = FakeCommerceRepository()
        repo.checkoutResults = [.failure(.network(maybeDelivered: true)),
                                .success(OrderCheckout(requestRef: "r", orderNumber: "N-2"))]
        repo.checkoutStatusResult = .failure(.unavailable)   // 404: no order yet

        let result = try await BusinessCheckoutUseCases(repository: repo).checkout(
            conversationId: conversation, request: cart(id: "r", status: .confirmed), currency: "BIF", maxTotal: "30000")

        XCTAssertEqual(result.orderNumber, "N-2")
        XCTAssertEqual(repo.checkouts.count, 2)
        XCTAssertEqual(repo.checkouts[0].currency, repo.checkouts[1].currency)
        XCTAssertEqual(repo.checkouts[0].maxTotal, repo.checkouts[1].maxTotal)
    }

    func test_aRefusal_isNotRetried() async {
        let repo = FakeCommerceRepository()
        repo.checkoutResults = [.failure(.refused(code: "CHAT_COMMERCE_004", message: "stock"))]
        do {
            _ = try await BusinessCheckoutUseCases(repository: repo).checkout(
                conversationId: conversation, request: cart(id: "r", status: .confirmed), currency: "BIF", maxTotal: "30000")
            XCTFail("no refusal")
        } catch {
            guard case .refused? = error as? BusinessError else { return XCTFail("\(error)") }
        }
        XCTAssertEqual(repo.checkouts.count, 1)
        XCTAssertEqual(repo.checkoutStatusReads, 0)
    }
}
