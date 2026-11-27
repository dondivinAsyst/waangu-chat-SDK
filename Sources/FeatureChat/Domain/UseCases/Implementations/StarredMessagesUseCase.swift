// FeatureChat/Domain/UseCases/Implementations/StarredMessagesUseCase.swift

import Foundation

final class LoadStarredMessagesUseCase: LoadStarredMessagesUseCaseProtocol {
    private let repository: DiscussionRepositoryProtocol
    private let pageSize: Int

    init(repository: DiscussionRepositoryProtocol, pageSize: Int = 50) {
        self.repository = repository
        self.pageSize = pageSize
    }

    func execute() async throws -> [StarredMessage] {
        try await repository.starredMessages(limit: pageSize)
    }
}
