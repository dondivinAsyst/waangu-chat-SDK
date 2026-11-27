//
//  CommerceConnectionUseCases.swift
//  FeatureChat
//
//  The Commerce connection status of a business, one row per provider.
//

import Foundation

protocol CommerceConnectionUseCasesProtocol: Sendable {
    func statuses(businessId: String) async throws -> [ConnectionStatus]
}

final class CommerceConnectionUseCases: CommerceConnectionUseCasesProtocol {

    private let repository: any CommerceRepositoryProtocol

    init(repository: any CommerceRepositoryProtocol) {
        self.repository = repository
    }

    /// `GET C` needs a provider, so each provider the deployment offers is read in turn. A business
    /// with no connection to one of them (`404`) shows that provider as "not connected".
    func statuses(businessId: String) async throws -> [ConnectionStatus] {
        var rows: [ConnectionStatus] = []
        for provider in try await repository.providers() {
            let connection = try await repository.connection(businessId: businessId, provider: provider.code)
            rows.append(ConnectionStatus(provider: provider, connection: connection))
        }
        return rows
    }
}
