//
//  CommerceConnectionViewModel.swift
//  FeatureChat
//
//  Read-only Commerce connection status of a business, one row per provider.
//

import Foundation

@MainActor
final class CommerceConnectionViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var statuses: [ConnectionStatus] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let useCases: any CommerceConnectionUseCasesProtocol

    init(business: BusinessSummary, useCases: any CommerceConnectionUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    func load() async {
        isLoading = statuses.isEmpty
        defer { isLoading = false }
        do {
            statuses = try await useCases.statuses(businessId: business.id)
            errorMessage = nil
        } catch {
            if statuses.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }
}
