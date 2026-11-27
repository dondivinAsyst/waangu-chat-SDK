//
//  VoiceNoteWireMetadataTests.swift
//  FeatureChatTests
//
//  MESSENGER-07.5 — `mediaDurationMs` 1…14,400,000 and `waveform` 1…128
//  integers 0…100, only on VOICE and AUDIO; a value out of range is left out.
//

import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

final class VoiceNoteWireMetadataTests: XCTestCase {

    func test_duration_inRange_isMilliseconds_andOutOfRange_isLeftOut() {
        XCTAssertEqual(VoiceNoteWireMetadata.durationMs(seconds: 4.2), 4_200)
        XCTAssertNil(VoiceNoteWireMetadata.durationMs(seconds: 0))
        XCTAssertNil(VoiceNoteWireMetadata.durationMs(seconds: 14_400.001))
        XCTAssertEqual(VoiceNoteWireMetadata.durationMs(seconds: 14_400), 14_400_000)
    }

    func test_waveform_isIntegersZeroToHundred() {
        XCTAssertEqual(VoiceNoteWireMetadata.waveform(levels: [0, 0.5, 1, 1.4, -0.2]), [0, 50, 100, 100, 0])
        XCTAssertNil(VoiceNoteWireMetadata.waveform(levels: []))
    }

    func test_waveform_isAtMost128Samples() {
        let levels = (0..<300).map { Float($0) / 300 }
        let wire = VoiceNoteWireMetadata.waveform(levels: levels)

        XCTAssertEqual(wire?.count, 128)
        XCTAssertEqual(wire?.first, 0)
    }

    func test_wireBackToThePhone() {
        XCTAssertEqual(VoiceNoteWireMetadata.levels(waveform: [0, 50, 100]), [0, 0.5, 1])
        XCTAssertEqual(VoiceNoteWireMetadata.durationSeconds(ms: 4_200), 4.2)
        XCTAssertNil(VoiceNoteWireMetadata.durationSeconds(ms: nil))
    }

    /// An Android voice note carries them only in the message's own fields.
    func test_inboundTopLevelFields_fillAContentWithout() throws {
        let json = """
        {"senderId":"peer","senderName":"Peer","codeMessage":"v1","conversationId":"c",
         "typeMessage":"VOICE","content":"{\\"url\\":\\"https://x/v.m4a\\"}",
         "mediaDurationMs":4200,"waveform":[0,50,100]}
        """
        let dto = try JSONDecoder().decode(InboundMessageDTO.self, from: Data(json.utf8))
        let model = try XCTUnwrap(MessageModelMapper.toModel(from: dto, fieldCrypto: PassthroughFieldCrypto()))

        XCTAssertEqual(model.content.durationSeconds, 4.2)
        XCTAssertEqual(model.content.waveform, [0, 0.5, 1])
    }

    func test_aMalformedWaveform_doesNotDropTheMessage() throws {
        let json = """
        {"senderId":"peer","senderName":"Peer","codeMessage":"v2","typeMessage":"VOICE",
         "content":"{}","waveform":"oops"}
        """
        let dto = try JSONDecoder().decode(InboundMessageDTO.self, from: Data(json.utf8))
        XCTAssertNil(dto.waveform)
    }
}

private struct PassthroughFieldCrypto: FieldEncryptionServiceProtocol {
    func encrypt(_ value: String) -> String { value }
    func decrypt(_ value: String) -> String { value }
    func encryptOptional(_ value: String?) -> String? { value }
    func decryptOptional(_ value: String?) -> String? { value }
    func encryptData(_ data: Data) -> Data { data }
    func decryptData(_ data: Data) -> Data { data }
}
