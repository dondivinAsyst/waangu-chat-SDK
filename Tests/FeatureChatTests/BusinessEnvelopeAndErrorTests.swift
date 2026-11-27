//
//  BusinessEnvelopeAndErrorTests.swift
//  FeatureChatTests
//
//  The three response shapes of Business V3, both paging styles, and the mapping of failures.
//  Unit level: decodes fixed JSON, calls no server.
//

import XCTest
import WaanguNetworkKit
@testable import WaanguFeatureChat

final class BusinessEnvelopeAndErrorTests: XCTestCase {

    private let session = BusinessEnvelopeReader.SessionIdentity(tenantId: "tenant-1", userId: "user-1")

    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    // MARK: - Identity envelope: data.result

    private struct Row: Decodable, Equatable { let id: String }

    func test_identity_readsTheResult() throws {
        let response = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, """
        {"statusCode":200,"data":{"contractVersion":1,"tenantId":"tenant-1","actorUserId":"user-1","result":{"id":"b1"}}}
        """)
        XCTAssertEqual(try BusinessEnvelopeReader.result(response, session: session), Row(id: "b1"))
    }

    func test_identity_tenantOrActorMismatch_isRefused() throws {
        let otherTenant = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, """
        {"data":{"contractVersion":1,"tenantId":"other","actorUserId":"user-1","result":{"id":"b1"}}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.result(otherTenant, session: session)) {
            XCTAssertEqual($0 as? BusinessError, .contractMismatch)
        }
        let otherActor = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, """
        {"data":{"contractVersion":1,"tenantId":"tenant-1","actorUserId":"someone","result":{"id":"b1"}}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.result(otherActor, session: session)) {
            XCTAssertEqual($0 as? BusinessError, .contractMismatch)
        }
    }

    func test_identity_ids_areComparedIgnoringCase() throws {
        let response = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, """
        {"data":{"contractVersion":1,"tenantId":"TENANT-1","actorUserId":"USER-1","result":{"id":"b1"}}}
        """)
        XCTAssertNoThrow(try BusinessEnvelopeReader.result(response, session: session))
    }

    func test_identity_unknownContractVersion_isRefused() throws {
        let response = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, """
        {"data":{"contractVersion":2,"tenantId":"tenant-1","actorUserId":"user-1","result":{"id":"b1"}}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.result(response, session: session)) {
            XCTAssertEqual($0 as? BusinessError, .contractMismatch)
        }
    }

    func test_identity_aWriteWithAnEmptyEnvelope_stillSucceeded() throws {
        let response = try decode(IdentityAPIResponse<BusinessIdentityDataDTO<Row>>.self, #"{"statusCode":200}"#)
        XCTAssertNoThrow(try BusinessEnvelopeReader.acknowledge(response, session: session))
    }

    // MARK: - Identity: categories come directly in `data`

    func test_identity_categoriesAreReadDirectlyInData() throws {
        let response = try decode(IdentityAPIResponse<[Row]>.self, #"{"data":[{"id":"retail"},{"id":"food"}]}"#)
        XCTAssertEqual(try BusinessEnvelopeReader.data(response), [Row(id: "retail"), Row(id: "food")])
    }

    // MARK: - Core / Integration envelope

    func test_core_readsData() throws {
        let response = try decode(ChatCoreAPIResponse<Row>.self, #"{"success":true,"data":{"id":"c1"}}"#)
        XCTAssertEqual(try BusinessEnvelopeReader.payload(response), Row(id: "c1"))
    }

    func test_core_versionConflictCode_isAConflict() throws {
        let response = try decode(ChatCoreAPIResponse<Row>.self, """
        {"success":false,"error":{"code":"CHAT_COMMERCE_003","message":"technical text"}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.payload(response)) {
            XCTAssertEqual($0 as? BusinessError, .versionConflict)
        }
    }

    func test_core_refusalCode_keepsTheCode() throws {
        let response = try decode(ChatCoreAPIResponse<Row>.self, """
        {"success":false,"error":{"code":"CHAT_COMMERCE_004","message":"out of stock"}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.payload(response)) {
            guard case .refused(let code, _)? = $0 as? BusinessError else { return XCTFail("\($0)") }
            XCTAssertEqual(code, "CHAT_COMMERCE_004")
        }
    }

    func test_core_anUnknownCode_isAServerError() throws {
        let response = try decode(ChatCoreAPIResponse<Row>.self, """
        {"success":false,"error":{"code":"SOMETHING_ELSE"}}
        """)
        XCTAssertThrowsError(try BusinessEnvelopeReader.payload(response)) {
            guard case .server(let code, _)? = $0 as? BusinessError else { return XCTFail("\($0)") }
            XCTAssertEqual(code, "SOMETHING_ELSE")
        }
    }

    // MARK: - Paging

    func test_offsetPaging_readsHasMore() throws {
        let dto = try decode(BusinessOffsetPageDTO<Row>.self, """
        {"items":[{"id":"a"},{"id":"b"}],"pagination":{"limit":2,"offset":4,"hasMore":true}}
        """)
        let page = BusinessPageMapper.offsetPage(dto, requestedLimit: 10, requestedOffset: 0) { $0.id }
        XCTAssertEqual(page.items, ["a", "b"])
        XCTAssertEqual(page.offset, 4)
        XCTAssertTrue(page.hasMore)
    }

    func test_offsetPaging_withoutPagination_isTheLastPage() throws {
        let dto = try decode(BusinessOffsetPageDTO<Row>.self, #"{"items":[{"id":"a"}]}"#)
        let page = BusinessPageMapper.offsetPage(dto, requestedLimit: 10, requestedOffset: 20) { $0.id }
        XCTAssertFalse(page.hasMore)
        XCTAssertEqual(page.offset, 20)
        XCTAssertEqual(page.limit, 10)
    }

    func test_cursorPaging_anEmptyCursor_meansNoNextPage() {
        let page = BusinessPageMapper.cursorPage(items: ["a"], nextCursor: "") { $0 }
        XCTAssertNil(page.nextCursor)
        let next = BusinessPageMapper.cursorPage(items: ["a"], nextCursor: "abc") { $0 }
        XCTAssertEqual(next.nextCursor, "abc")
    }

    // MARK: - Failure mapping

    func test_statuses_areMapped() {
        XCTAssertEqual(BusinessErrorMapper.map(APIError.unauthorized, isWrite: false), .sessionExpired)
        XCTAssertEqual(BusinessErrorMapper.map(APIError.forbidden, isWrite: false), .forbidden)
        XCTAssertEqual(BusinessErrorMapper.map(APIError.notFound, isWrite: false), .unavailable)
        XCTAssertEqual(BusinessErrorMapper.map(APIError.clientError(statusCode: 409, message: nil), isWrite: true),
                       .versionConflict)
        XCTAssertEqual(BusinessErrorMapper.map(APIError.rateLimited(endpointKey: "k"), isWrite: false),
                       .temporarilyUnavailable)
    }

    func test_aTimeout_onAWrite_mayHaveBeenDelivered_butNotOnARead() {
        XCTAssertEqual(BusinessErrorMapper.map(APIError.timeout, isWrite: true), .network(maybeDelivered: true))
        XCTAssertEqual(BusinessErrorMapper.map(APIError.timeout, isWrite: false), .network(maybeDelivered: false))
        // Refused before sending: nothing could have been delivered.
        XCTAssertEqual(BusinessErrorMapper.map(APIError.noInternetConnection, isWrite: true),
                       .network(maybeDelivered: false))
    }

    func test_aBusinessError_passesThroughUnchanged() {
        XCTAssertEqual(BusinessErrorMapper.map(BusinessError.forbidden, isWrite: true), .forbidden)
    }
}
