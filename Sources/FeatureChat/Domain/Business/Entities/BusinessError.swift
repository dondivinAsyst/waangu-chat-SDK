//
//  BusinessError.swift
//  FeatureChat
//
//  Business & Commerce V3 — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §7.
//

import Foundation

/// Why a Business, Integration or Core commerce call failed, in the terms the
/// screens act on (contract §7). Never a transport error.
public enum BusinessError: Error, Equatable, Sendable {

    /// 401: the chat session is no longer valid. Revalidate, offer to log in again.
    case sessionExpired

    /// 403: the action is not allowed for this account or role. Block it and
    /// refresh the rights shown.
    case forbidden

    /// 404: shown as "unavailable", without saying whether the object exists for
    /// another user or tenant.
    case unavailable

    /// 409 / `CHAT_COMMERCE_003`: the cart or order request changed. Re-read it,
    /// and only re-apply after the user saw the new version.
    case versionConflict

    /// 400 / `CHAT_COMMERCE_004`: cart, stock, currency, cap or Commerce refusal.
    /// `message` is the server's text, shown as-is; logic never reads it.
    case refused(code: String?, message: String?)

    /// 429 or a provider outage: back off, keep the retry references and the cart.
    case temporarilyUnavailable

    /// The request did not complete. `maybeDelivered` is `true` when a write may
    /// have reached the server (timeout, connection lost after sending): re-read
    /// before retrying, and retry with the same reference and body.
    case network(maybeDelivered: Bool)

    /// The input was refused on the device, before anything was sent. `field` names what
    /// to fix, e.g. `displayName`, `countryCode`, `hours`.
    case invalidInput(field: String)

    /// The Identity envelope does not match this session or this client
    /// (`contractVersion`, `tenantId` or `actorUserId`). Nothing from it is shown.
    case contractMismatch

    /// Anything else, kept verbatim so it can be logged.
    case server(code: String?, message: String?)
}
