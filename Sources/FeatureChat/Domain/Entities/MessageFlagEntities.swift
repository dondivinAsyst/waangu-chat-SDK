// FeatureChat/Domain/Entities/MessageFlagEntities.swift
//
// MESSENGER-05.7 and 22.1 — what a member can mark on a message.

import Foundation

/// Pin and star (MESSENGER-05.7).
///
/// A pin is shared with every member of the conversation, at most three at a
/// time; a star is for this account alone.
public enum MessageFlag: Sendable, Equatable {
    case pin
    case unpin
    case star
    case unstar

    /// Pins a conversation holds at most; the server refuses a fourth.
    public static let maxPinsPerConversation = 3
}

/// Why a message is reported (MESSENGER-22.1), as the server names it.
public enum MessageReportReason: String, CaseIterable, Sendable, Identifiable {
    case spam = "SPAM"
    case abuse = "ABUSE"
    case harassment = "HARASSMENT"
    case inappropriate = "INAPPROPRIATE"
    case violence = "VIOLENCE"
    case falseInfo = "FALSE_INFO"
    case hateSpeech = "HATE_SPEECH"
    case scam = "SCAM"
    case other = "OTHER"

    public var id: String { rawValue }
}

/// Core's answer to a message command (backend, 24 Nov 2026): `ACK` with
/// `SUCCESS`, or a refusal with `ERROR` and an English `reason`. Posted as the
/// object of `.messageCommandSettled`.
public struct MessageCommandOutcome: Sendable, Equatable {
    public let codeMessage: String
    /// Normalised, without underscores: `PIN`, `VOTEPOLL`, `POLLVOTED`…
    public let operation: String
    public let refused: Bool
    public let reason: String?
}

public extension Notification.Name {
    /// Core accepted or refused a message command; the object is a `MessageCommandOutcome`.
    static let messageCommandSettled = Notification.Name("messageCommandSettled")
}

/// `operation` of a refused command: Core's internal command name, normalised
/// without underscores like every ACK operation (backend, 24 Nov 2026). On a
/// success `operation` is the event type instead (`POLL_VOTED`…), so a success
/// is matched by `codeMessage`, not by these.
public enum MessageCommandOperation {
    public static let pin = "PIN"
    public static let unpin = "UNPIN"
    public static let star = "STAR"
    public static let unstar = "UNSTAR"
    public static let report = "REPORT"
    public static let forward = "FORWARD"
    public static let votePoll = "VOTEPOLL"
    public static let createPoll = "CREATEPOLL"
}
