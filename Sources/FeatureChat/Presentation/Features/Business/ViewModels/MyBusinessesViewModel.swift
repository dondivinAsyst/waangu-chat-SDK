//
//  MyBusinessesViewModel.swift
//  FeatureChat
//
//  "Mes entreprises": the businesses this user belongs to, page by page.
//

import Foundation

@MainActor
final class MyBusinessesViewModel: ObservableObject {

    @Published private(set) var businesses: [BusinessSummary] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    /// Only a `WAANGU_MERCHANT` account may create a business (the server answers 403 to any other).
    @Published private(set) var canCreate = false

    private let useCases: any BusinessSpacesUseCasesProtocol
    private let canCreateCheck: () async -> Bool
    private static let pageSize = 25
    /// `nil` once the last page was read.
    private var nextOffset: Int? = 0

    init(useCases: any BusinessSpacesUseCasesProtocol, canCreate: @escaping () async -> Bool = { false }) {
        self.useCases = useCases
        self.canCreateCheck = canCreate
    }

    var isEmpty: Bool { businesses.isEmpty && !isLoading && errorMessage == nil }

    /// More pages exist beyond the businesses read so far.
    var hasMore: Bool { nextOffset != nil }

    /// From this many businesses, the list gets a search field.
    static let searchThreshold = 6
    var showsSearch: Bool { businesses.count >= Self.searchThreshold }

    /// What the role gives access to in a business (`BusinessRole.accessLabels`).
    func accessLabels(for business: BusinessSummary) -> [String] {
        business.role?.accessLabels ?? []
    }

    /// The businesses whose name contains `query`, ignoring case and accents.
    func businesses(matching query: String) -> [BusinessSummary] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return businesses }
        return businesses.filter {
            $0.displayName.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    /// Reads the first page again: what changed elsewhere, or a business just created.
    func reload() async {
        canCreate = await canCreateCheck()
        nextOffset = 0
        await loadPage(replacing: true)
    }

    /// Asks for the next page when the row on screen is the last one.
    func loadMoreIfNeeded(current: BusinessSummary) async {
        guard current.id == businesses.last?.id, nextOffset != nil, !isLoading else { return }
        await loadPage(replacing: false)
    }

    func dismissError() { errorMessage = nil }

    private func loadPage(replacing: Bool) async {
        guard let offset = nextOffset, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await useCases.myBusinesses(limit: Self.pageSize, offset: offset)
            businesses = replacing ? page.items : businesses + page.items
            nextOffset = page.nextOffset
            errorMessage = nil
        } catch {
            // A failed refresh must not wipe a list that is already on screen.
            if businesses.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }
}
