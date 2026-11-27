//
//  BusinessEnvelopeReader.swift
//  FeatureChat
//
//  Reads the three response shapes of Business V3 —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §1:
//  - Identity Business: `data.result`, after checking `contractVersion`,
//    `tenantId` and `actorUserId` against the session;
//  - Identity direct (`/businesses/categories`, `/customers`): `data`;
//  - Integration and Core: `data` of `ChatCoreAPIResponse`, refusal in `error.code`.
//

import Foundation

enum BusinessEnvelopeReader {

    /// The only Identity Business contract version this client reads.
    static let supportedContractVersion = 1

    /// Who the session is, to check an Identity Business envelope against.
    /// Empty values are not checked (session not loaded yet).
    struct SessionIdentity: Equatable, Sendable {
        let tenantId: String
        let userId: String
    }

    // MARK: - Identity Business (`data.result`)

    static func result<Result>(
        _ response: IdentityAPIResponse<BusinessIdentityDataDTO<Result>>,
        session: SessionIdentity
    ) throws -> Result {
        let data = try checked(response, session: session)
        guard let result = data.result else { throw BusinessError.server(code: nil, message: "missing result") }
        return result
    }

    /// A write whose `result` the contract does not describe. Nothing from it is
    /// shown, so it is checked only when it declares a `contractVersion`: a write
    /// answering with an empty envelope, or one without that block, still succeeded.
    static func acknowledge<Result>(
        _ response: IdentityAPIResponse<BusinessIdentityDataDTO<Result>>,
        session: SessionIdentity
    ) throws {
        guard let data = response.data, data.contractVersion != nil else { return }
        _ = try checked(response, session: session)
    }

    private static func checked<Result>(
        _ response: IdentityAPIResponse<BusinessIdentityDataDTO<Result>>,
        session: SessionIdentity
    ) throws -> BusinessIdentityDataDTO<Result> {
        guard let data = response.data else {
            throw BusinessError.server(code: response.code, message: "missing data")
        }
        guard data.contractVersion == supportedContractVersion,
              matches(data.tenantId, session.tenantId),
              matches(data.actorUserId, session.userId)
        else { throw BusinessError.contractMismatch }
        return data
    }

    /// Ids may differ in case only (see the UUID rule): compared case-insensitively.
    private static func matches(_ received: String?, _ expected: String) -> Bool {
        guard !expected.isEmpty, let received, !received.isEmpty else { return true }
        return received.caseInsensitiveCompare(expected) == .orderedSame
    }

    // MARK: - Identity direct (`data`)

    static func data<Payload>(_ response: IdentityAPIResponse<Payload>) throws -> Payload {
        guard let data = response.data else {
            throw BusinessError.server(code: response.code, message: "missing data")
        }
        return data
    }

    // MARK: - Integration and Core

    static func payload<Payload>(_ response: ChatCoreAPIResponse<Payload>) throws -> Payload {
        try checkSuccess(response)
        guard let data = response.data else { throw BusinessError.server(code: nil, message: "missing data") }
        return data
    }

    /// A write whose `data` the contract does not describe.
    static func acknowledge<Payload>(_ response: ChatCoreAPIResponse<Payload>) throws {
        try checkSuccess(response)
    }

    /// A refusal code wins over `success`, which may be inconsistent (same rule
    /// as Chat Core Finance). `statusCode` in the body is not trusted (§8.11).
    private static func checkSuccess<Payload>(_ response: ChatCoreAPIResponse<Payload>) throws {
        if let code = response.error?.code, !code.isEmpty {
            throw BusinessErrorMapper.refusal(code: code, message: response.error?.message ?? response.message)
        }
        guard response.success else {
            throw BusinessError.server(code: nil, message: response.message)
        }
    }
}
