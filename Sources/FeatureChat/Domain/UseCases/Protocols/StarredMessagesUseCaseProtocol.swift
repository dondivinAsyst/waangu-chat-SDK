// FeatureChat/Domain/UseCases/Protocols/StarredMessagesUseCaseProtocol.swift

import Foundation

/// The Starred messages list (MESSENGER-05.7), latest first.
public protocol LoadStarredMessagesUseCaseProtocol {
    func execute() async throws -> [StarredMessage]
}
