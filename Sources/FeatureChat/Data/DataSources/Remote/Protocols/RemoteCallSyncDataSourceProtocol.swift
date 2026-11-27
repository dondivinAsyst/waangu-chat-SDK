//
//  RemoteCallSyncDataSourceProtocol.swift
//  FeatureChat
//
//  Protocol for remote call history synchronization data source
//

import Foundation

public protocol RemoteCallSyncDataSourceProtocol {
    /// Fetches calls changed since the given date.
    /// - Parameters:
    ///   - since: Optional date to fetch changes from (nil = all calls)
    ///   - limit: Maximum number of calls per page
    /// - Returns: Call sync response with the changed calls
    func syncCalls(since: Date?, limit: Int) async throws -> CallSyncResponseDTO

    /// The same call with the page cursor of the previous answer (`hasMore`), sent with the same
    /// `since`. A source that has no cursor ignores it.
    func syncCalls(since: Date?, limit: Int, cursor: String?) async throws -> CallSyncResponseDTO
}

extension RemoteCallSyncDataSourceProtocol {
    /// Default for a source written before the cursor existed: the cursor is ignored.
    public func syncCalls(since: Date?, limit: Int, cursor: String?) async throws -> CallSyncResponseDTO {
        try await syncCalls(since: since, limit: limit)
    }
}
