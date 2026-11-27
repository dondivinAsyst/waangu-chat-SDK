//
//  CommerceStatisticsUseCases.swift
//  FeatureChat
//
//  Commerce statistics of one place over a period.
//

import Foundation

protocol CommerceStatisticsUseCasesProtocol: Sendable {
    func statistics(businessId: String, locationId: String, range: StatisticsRange) async throws -> CommerceStatistics
}

final class CommerceStatisticsUseCases: CommerceStatisticsUseCasesProtocol {

    private let repository: any ConversationCommerceRepositoryProtocol

    init(repository: any ConversationCommerceRepositoryProtocol) {
        self.repository = repository
    }

    func statistics(businessId: String, locationId: String, range: StatisticsRange) async throws -> CommerceStatistics {
        let period = range.interval()
        return try await repository.commerceStatistics(
            businessId: businessId, locationId: locationId, from: period.from, to: period.to)
    }
}
