//
//  CommandRefusalTests.swift
//  FeatureChatTests
//
//  Core's answers to message commands (backend, 24 Nov 2026): a refusal is an
//  `ACK` on `waangu-chat/{userId}` with `status: "ERROR"`, `operation` the
//  command's internal name and the reason in `error`. Votes name options by
//  their text, and two options may not read the same.
//

import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

@MainActor
final class CommandRefusalTests: XCTestCase {

    private func json(_ object: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }

    private func payload(of event: ChatSyncEventDTO?) -> [String: Any] {
        guard let data = event?.payload?.rawData,
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [:] }
        return object
    }

    // MARK: Parser

    func test_aRefusedPin_isACommandSettledEvent_withItsReason() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "operation": "PIN", "status": "ERROR",
            "error": "A conversation holds 3 pinned messages at most",
            "codeMessage": "m1", "conversationId": "c1"
        ]))

        XCTAssertEqual(event?.type, ChatSyncEventDTO.commandSettledType)
        XCTAssertEqual(event?.referenceId, "m1")
        let body = payload(of: event)
        XCTAssertEqual(body["operation"] as? String, "PIN")
        XCTAssertEqual(body["status"] as? String, "ERROR")
        XCTAssertEqual(body["error"] as? String, "A conversation holds 3 pinned messages at most")
    }

    func test_aRefusedVote_keepsItsOperationWithoutUnderscore() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "operation": "VOTE_POLL", "status": "ERROR",
            "error": "This poll is closed", "codeMessage": "p1"
        ]))
        XCTAssertEqual(payload(of: event)["operation"] as? String, MessageCommandOperation.votePoll)
    }

    /// Core answers `send-message` with `operation: "SEND"` (1 Dec 2026). It fell through to the
    /// generic command answer, so the message never showed as failed and could not be retried.
    func test_aRefusedSend_marksTheMessageFailed() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "payload": NSNull(), "operation": "SEND", "status": "ERROR",
            "codeMessage": "m1", "conversationId": "c1", "oldConversationId": NSNull(),
            "userId": "u1", "error": "UNKNOWN: Application error processing RPC",
            "timestamp": 1_796_138_716_280
        ]))

        XCTAssertEqual(event?.type, "send_failed")
        XCTAssertEqual(event?.referenceId, "m1")
        XCTAssertEqual(event?.conversationId, "c1")
    }

    func test_anAcceptedSend_isASentReceipt() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "operation": "SEND", "status": "SUCCESS", "codeMessage": "m1"
        ]))
        XCTAssertEqual(event?.type, "sent_receipt")
    }

    /// `ERROR` was not read as a failure: a refused edit went unnoticed.
    func test_anEditRefusedWithError_isAModifyFailure() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "operation": "MESSAGE_MODIFIED", "status": "ERROR", "codeMessage": "m1"
        ]))
        XCTAssertEqual(event?.type, "modify_failed")
    }

    func test_aDeliveryAck_isNoAnswerToACommand() {
        let event = ChatMqttEventParser.parse(data: json([
            "eventType": "ACK", "operation": "MESSAGE_DELIVERED", "status": "SUCCESS", "codeMessage": "m1"
        ]))
        XCTAssertNil(event)
    }

    // MARK: Tracker

    func test_tracker_refusal_ofTheTrackedOperation_isReported() async {
        let center = NotificationCenter()
        let tracker = MessageCommandTracker(timeoutSeconds: 5, center: center)
        var result: MessageCommandTracker.Result?
        tracker.track(codeMessage: "m1", refusedAs: [MessageCommandOperation.pin]) { result = $0 }

        tracker.settle(MessageCommandOutcome(codeMessage: "m1", operation: "STAR", refused: true, reason: "x"))
        XCTAssertNil(result, "a refusal of another command on the same message is not this one's")

        tracker.settle(MessageCommandOutcome(codeMessage: "m1", operation: "PIN", refused: true, reason: "full"))
        XCTAssertEqual(result, .refused(reason: "full"))
    }

    func test_tracker_noAnswer_timesOut() async throws {
        let tracker = MessageCommandTracker(timeoutSeconds: 0.05, center: NotificationCenter())
        let expectation = expectation(description: "timed out")
        tracker.track(codeMessage: "m1") { result in
            XCTAssertEqual(result, .timedOut)
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 2)
    }

    func test_tracker_success_endsTheWait() {
        let tracker = MessageCommandTracker(timeoutSeconds: 5, center: NotificationCenter())
        var result: MessageCommandTracker.Result?
        tracker.track(codeMessage: "m1", refusedAs: [MessageCommandOperation.votePoll]) { result = $0 }
        tracker.settle(MessageCommandOutcome(codeMessage: "m1", operation: "POLLVOTED", refused: false, reason: nil))
        XCTAssertEqual(result, .accepted)
    }

    // MARK: Votes by text

    private let poll = PollContent(question: "Lunch?", options: [
        PollOption(id: "a", text: "Pizza"),
        PollOption(id: "b", text: "Sushi")
    ])

    func test_vote_sendsTheOptionText() {
        let voted = PollVoteMerger.applySelection(["b"], voterId: "me", to: poll)
        XCTAssertEqual(PollVoteMerger.wireSelection(of: "me", in: voted), ["Sushi"])
    }

    func test_inboundVote_byIdTextOrPosition_reachesTheSameOption() {
        XCTAssertEqual(PollVoteMerger.resolveOptionIds(["b"], in: poll), ["b"])
        XCTAssertEqual(PollVoteMerger.resolveOptionIds(["Sushi"], in: poll), ["b"])
        XCTAssertEqual(PollVoteMerger.resolveOptionIds(["1"], in: poll), ["b"])
        XCTAssertEqual(PollVoteMerger.resolveOptionIds(["Tacos", "9"], in: poll), [])

        let voted = PollVoteMerger.applySelection(["Pizza"], voterId: "peer", to: poll)
        XCTAssertEqual(voted.selection(of: "peer"), ["a"])
    }

    func test_twoOptionsReadingTheSame_areRefused() {
        XCTAssertTrue(PollContent.hasDuplicateOptions(["Pizza", " pizza "]))
        XCTAssertFalse(PollContent.hasDuplicateOptions(["Pizza", "Sushi", ""]))
    }
}
