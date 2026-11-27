//
//  BusinessCommerceEventTests.swift
//  FeatureChatTests
//
//  The three commerce system messages, as the history sync and realtime read them.
//  Unit level: fixed content strings.
//

import XCTest
@testable import WaanguFeatureChat

final class BusinessCommerceEventTests: XCTestCase {

    private func content(event: String, extra: String = "") -> String {
        #"{"text":"Votre commande est prête.","event":"\#(event)","orderRequestId":"req-1"\#(extra)}"#
    }

    func test_created_isRead() throws {
        let event = try XCTUnwrap(CommerceOrderEventParser.parse(content(
            event: "COMMERCE_ORDER_CREATED",
            extra: #","orderNumber":"N-42","orderStatus":"PENDING","paymentStatus":"UNPAID","deliveryStatus":"NONE""#)))
        XCTAssertEqual(event.kind, .created)
        XCTAssertEqual(event.orderRequestId, "req-1")
        XCTAssertEqual(event.orderNumber, "N-42")
        XCTAssertEqual(event.paymentStatus, "UNPAID")
        XCTAssertEqual(event.text, "Votre commande est prête.")
    }

    func test_updated_andDecided_areRead() throws {
        XCTAssertEqual(CommerceOrderEventParser.parse(content(event: "COMMERCE_ORDER_UPDATED"))?.kind, .updated)
        XCTAssertEqual(CommerceOrderEventParser.parse(content(event: "COMMERCE_ORDER_REQUEST_DECIDED"))?.kind, .decided)
    }

    func test_anEventWithoutARequestId_isNotAnEvent() {
        let text = #"{"text":"x","event":"COMMERCE_ORDER_CREATED"}"#
        XCTAssertNil(CommerceOrderEventParser.parse(text))
    }

    func test_anUnknownEvent_andPlainText_areNotEvents() {
        XCTAssertNil(CommerceOrderEventParser.parse(content(event: "COMMERCE_ORDER_SOMETHING")))
        XCTAssertNil(CommerceOrderEventParser.parse("Bonjour"))
        XCTAssertNil(CommerceOrderEventParser.parse(#"{"event":"CONVERSATION_CREATED"}"#))
    }

    func test_theEventsOwnWords_areNotReadAsAnotherKind() {
        // The text is free: a line that mentions a blocked contact stays a commerce line.
        let tricky = #"{"text":"CONTACT_BLOCKED CONVERSATION_CREATED","event":"COMMERCE_ORDER_UPDATED","orderRequestId":"r"}"#
        guard case .commerceOrder(let event) = ConversationSystemRecord.kind(content: tricky) else {
            return XCTFail("not read as a commerce event")
        }
        XCTAssertEqual(event.orderRequestId, "r")
    }

    func test_conversationCreated_isStillHousekeeping() {
        XCTAssertEqual(ConversationSystemRecord.kind(content: "CONVERSATION_CREATED"), .conversationCreated)
    }
}
