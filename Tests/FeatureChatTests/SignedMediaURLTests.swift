//
//  SignedMediaURLTests.swift
//  FeatureChatTests
//
//  MESSENGER-06.2 — a signed media link expires after 15 minutes; its storage
//  key is recovered from the path and renewed with `presigned-download`. An
//  unsigned link is left alone and costs no request.
//

import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

final class SignedMediaURLTests: XCTestCase {

    func test_signedPathStyleLink_givesTheKeyWithoutTheBucket() {
        let link = "http://192.168.30.43:9000/waangu-chat-media/default/message/WAANGU_1.jpg"
            + "?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Expires=900&X-Amz-Signature=abc"

        XCTAssertEqual(SignedMediaURL.storageKey(of: link), "default/message/WAANGU_1.jpg")
    }

    func test_unsignedLink_isLeftAlone() {
        let link = "http://192.168.30.43:9000/waangu-chat-media/default/message/WAANGU_1786974925909.jpg"

        XCTAssertNil(SignedMediaURL.storageKey(of: link))
    }

    func test_signedLinkWithoutAKey_givesNothing() {
        XCTAssertNil(SignedMediaURL.storageKey(of: "https://host/bucket?X-Amz-Signature=abc"))
    }

    func test_presignedDownloadRoute_carriesTheKeyInTheQuery() {
        let endpoint = FileUploadEndpoints.presignedDownload(key: "default/message/a b+c.jpg")

        XCTAssertEqual(endpoint.path, "/chat-core/media/presigned-download?key=default/message/a%20b%2Bc.jpg")
        XCTAssertEqual(endpoint.method, .post)
        XCTAssertNil(endpoint.parameters)
    }
}
