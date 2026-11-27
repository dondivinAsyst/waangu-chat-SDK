//
//  ReplyWireIdTests.swift
//  FeatureChatTests
//
//  The server reads a reply only from the top-level `reply`: the quoted
//  message's id as a plain string (backend, 23 Nov 2026).
//

import XCTest
@testable import WaanguFeatureChat

final class ReplyWireIdTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_791_000_000)

    func test_aReply_sendsTheQuotedMessagesId() {
        let quoted = MessageDataItem(codeMessage: "q-1", message: WaanguFeatureChat.MessageContent(text: "hi"), createdAt: now)

        XCTAssertEqual(MessageReplyWireCodec.wireReplyId(from: .message(quoted)), "q-1")
    }

    func test_aReplyToAStatus_sendsNoId() {
        var status = MessageDataItem(codeMessage: "story-1", message: WaanguFeatureChat.MessageContent(text: ""), createdAt: now)
        status.typeMessage = .STATUS

        XCTAssertNil(MessageReplyWireCodec.wireReplyId(from: .message(status)))
        XCTAssertNil(MessageReplyWireCodec.wireReplyId(from: nil))
    }

    /// Android and the server send the plain id; the old JSON still reads.
    func test_inboundPlainReplyId_isTheQuotedMessage() throws {
        let json = """
        {"senderId":"peer","senderName":"Peer","codeMessage":"m2","typeMessage":"TEXT",
         "content":"{\\"text\\":\\"yes\\"}","reply":"q-1"}
        """
        let dto = try JSONDecoder().decode(InboundMessageDTO.self, from: Data(json.utf8))

        XCTAssertEqual(dto.replyToMessageId, "q-1")
    }
}
