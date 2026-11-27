//
//  BusinessPage.swift
//  FeatureChat
//
//  The two paging styles of the Business V3 contract (§1).
//

import Foundation

/// Identity Business paging: `{ items, pagination: { limit, offset, hasMore } }`.
public struct BusinessOffsetPage<Item: Sendable>: Sendable {
    public let items: [Item]
    public let limit: Int
    public let offset: Int
    public let hasMore: Bool

    public init(items: [Item], limit: Int, offset: Int, hasMore: Bool) {
        self.items = items
        self.limit = limit
        self.offset = offset
        self.hasMore = hasMore
    }

    /// The next page starts at `offset + limit` (contract §1). Nil when there is none.
    public var nextOffset: Int? { hasMore ? offset + limit : nil }
}

/// Commerce paging: `{ items, nextCursor }`.
///
/// `nextCursor` is sent back exactly as received, with the same filters, and
/// paging stops when it is nil (contract §1).
public struct BusinessCursorPage<Item: Sendable>: Sendable {
    public let items: [Item]
    public let nextCursor: String?

    public init(items: [Item], nextCursor: String?) {
        self.items = items
        self.nextCursor = nextCursor
    }

    public var hasMore: Bool { nextCursor != nil }
}
