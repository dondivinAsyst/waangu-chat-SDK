//
//  BusinessErrorMapper.swift
//  FeatureChat
//
//  Transport failures and server refusals → `BusinessError` —
//  INTEGRATION-MOBILE-WEB-BUSINESS-3.md §7.
//

import Foundation
import WaanguNetworkKit

enum BusinessErrorMapper {

    /// Core's refusal codes (§7).
    static let conflictCode = "CHAT_COMMERCE_003"
    static let refusalCode = "CHAT_COMMERCE_004"

    /// Runs one remote call and reports any failure as a `BusinessError`.
    ///
    /// - Parameter isWrite: `true` when the call can change server state, so a
    ///   failure after sending may hide a success (`maybeDelivered`).
    static func capture<T>(isWrite: Bool, _ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch {
            throw map(error, isWrite: isWrite)
        }
    }

    static func map(_ error: Error, isWrite: Bool) -> BusinessError {
        if let business = error as? BusinessError { return business }
        guard let apiError = error as? APIError else {
            return .server(code: nil, message: error.localizedDescription)
        }

        switch apiError {
        case .unauthorized:
            return .sessionExpired
        case .forbidden:
            return .forbidden
        case .notFound:
            return .unavailable
        case .badRequest(let message):
            return .refused(code: nil, message: message)
        case .clientError(let statusCode, let message):
            switch statusCode {
            case 400: return .refused(code: nil, message: message)
            case 409: return .versionConflict
            default:  return .server(code: String(statusCode), message: message)
            }
        case .rateLimited, .circuitBreakerOpen, .serverError:
            return .temporarilyUnavailable
        // Refused on the device: nothing left.
        case .noInternetConnection, .invalidURL, .sslError:
            return .network(maybeDelivered: false)
        // Possibly after sending: a write may have gone through.
        case .timeout, .networkConnectionLost, .networkError, .cancelled:
            return .network(maybeDelivered: isWrite)
        case .invalidResponse, .emptyResponse, .decodingError, .unknown, .custom:
            return .server(code: nil, message: apiError.errorDescription)
        }
    }

    /// A refusal named in `error.code` of a Core or Integration envelope.
    ///
    /// The client hands the body over without its HTTP status (see
    /// `BusinessErrorEnvelopeEndpoint`), so the code is what decides here.
    static func refusal(code: String, message: String?) -> BusinessError {
        switch code {
        case conflictCode: return .versionConflict
        case refusalCode:  return .refused(code: code, message: message)
        default:           return .server(code: code, message: message)
        }
    }
}
