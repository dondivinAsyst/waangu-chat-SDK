//
//  CommerceStatisticsViewModel.swift
//  FeatureChat
//
//  Commerce statistics of one place over a period, for the roles that manage order requests.
//

import Foundation

@MainActor
final class CommerceStatisticsViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var locations: [BusinessLocation] = []
    @Published var selectedLocationId = ""
    @Published var range: StatisticsRange = .last7Days
    @Published private(set) var statistics: CommerceStatistics?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let statisticsUseCases: any CommerceStatisticsUseCasesProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol

    init(business: BusinessSummary, statistics: any CommerceStatisticsUseCasesProtocol,
         spaces: any BusinessSpacesUseCasesProtocol) {
        self.business = business
        self.statisticsUseCases = statistics
        self.spaces = spaces
    }

    /// The server counts requests by the four Chat states; shown in that order, then any other.
    var requestCounts: [(status: String, count: Int)] {
        let known = ["DRAFT", "SUBMITTED", "CONFIRMED", "CANCELLED"]
        let counts = statistics?.requestsByStatus ?? [:]
        let ordered = known.compactMap { status in counts[status].map { (status, $0) } }
        let others = counts.keys.filter { !known.contains($0) }.sorted().map { ($0, counts[$0] ?? 0) }
        return ordered + others
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            if locations.isEmpty {
                locations = try await spaces.locations(businessId: business.id).filter(\.isActive)
                if selectedLocationId.isEmpty { selectedLocationId = locations.first?.id ?? "" }
            }
            await reload()
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// A new place or period reads the statistics again.
    func reload() async {
        guard !selectedLocationId.isEmpty else { statistics = nil; return }
        do {
            statistics = try await statisticsUseCases.statistics(
                businessId: business.id, locationId: selectedLocationId, range: range)
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
