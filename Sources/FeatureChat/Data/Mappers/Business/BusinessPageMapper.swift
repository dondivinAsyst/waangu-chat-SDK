//
//  BusinessPageMapper.swift
//  FeatureChat
//
//  Paging DTOs → `BusinessOffsetPage` / `BusinessCursorPage` (contract §1).
//

import Foundation

enum BusinessPageMapper {

    /// Identity paging. When `pagination` is missing, the page is taken as the
    /// last one, at the offset and limit that were asked for.
    static func offsetPage<DTO: Decodable, Item: Sendable>(
        _ dto: BusinessOffsetPageDTO<DTO>,
        requestedLimit: Int,
        requestedOffset: Int,
        transform: (DTO) -> Item?
    ) -> BusinessOffsetPage<Item> {
        BusinessOffsetPage(
            items: (dto.items ?? []).compactMap(transform),
            limit: dto.pagination?.limit ?? requestedLimit,
            offset: dto.pagination?.offset ?? requestedOffset,
            hasMore: dto.pagination?.hasMore ?? false
        )
    }

    /// Commerce paging. An empty `nextCursor` is treated like `null`: there is no next page.
    static func cursorPage<DTO, Item: Sendable>(
        items: [DTO]?,
        nextCursor: String?,
        transform: (DTO) -> Item?
    ) -> BusinessCursorPage<Item> {
        let cursor = nextCursor.flatMap { $0.isEmpty ? nil : $0 }
        return BusinessCursorPage(items: (items ?? []).compactMap(transform), nextCursor: cursor)
    }
}
