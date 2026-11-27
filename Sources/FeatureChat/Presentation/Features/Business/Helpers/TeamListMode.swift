//
//  TeamListMode.swift
//  FeatureChat
//
//  What the chat list screen needs to show a business's team inbox instead of the user's own:
//  which business, and how to read the server again. Everything else is the chat list as it is.
//

import Foundation

struct TeamListMode {
    let business: BusinessSummary
    /// Reads the team inbox from the server into the local rows (a `403` purges them).
    let refresh: () async throws -> Void
}
