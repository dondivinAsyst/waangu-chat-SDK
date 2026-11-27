//
//  CommerceConnection.swift
//  FeatureChat
//
//  The read-only status of a business's Commerce connection — backend answer B5 (11 Nov).
//  The setup (merchant, establishment and outlet ids) is done by operations and is not ours.
//

import Foundation

public struct CommerceConnection: Equatable, Sendable {

    public enum Status: Equatable, Sendable {
        /// Waiting for access to be granted.
        case pendingAccess
        case ready
        case disabled
        /// A status this client does not know: shown as received.
        case other(String)

        public init(rawValue: String) {
            switch rawValue.uppercased() {
            case "PENDING_ACCESS": self = .pendingAccess
            case "READY":          self = .ready
            case "DISABLED":       self = .disabled
            default:               self = .other(rawValue)
            }
        }
    }

    public let provider: String
    public let status: Status
    /// A past date means the connection is to be re-checked.
    public let verifiedUntil: Date?
    public let verifiedCapabilities: [String]

    public init(provider: String, status: Status, verifiedUntil: Date? = nil, verifiedCapabilities: [String] = []) {
        self.provider = provider
        self.status = status
        self.verifiedUntil = verifiedUntil
        self.verifiedCapabilities = verifiedCapabilities
    }

    /// `true` when `verifiedUntil` is in the past.
    public func needsReverification(at now: Date = Date()) -> Bool {
        guard let verifiedUntil else { return false }
        return verifiedUntil < now
    }
}

/// One provider and, if the business has one, its connection. A business with no connection to a
/// provider answers `404`: `connection` is then nil.
public struct ConnectionStatus: Identifiable, Equatable, Sendable {
    public let provider: CommerceProvider
    public let connection: CommerceConnection?

    public var id: String { provider.code }

    public init(provider: CommerceProvider, connection: CommerceConnection?) {
        self.provider = provider
        self.connection = connection
    }
}
