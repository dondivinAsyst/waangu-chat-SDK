//
//  MessageEditError.swift
//  FeatureChat
//
//  Why an edit was not sent.
//

import Foundation

public enum MessageEditError: Error, Equatable, Sendable {
    /// The message has not been accepted by the server yet (pending or failed):
    /// there is nothing on the server to edit.
    case notYetSent
    /// The conversation has no id the server knows, so the edit has nowhere to go.
    case conversationUnavailable
}
