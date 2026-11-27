//
//  BusinessDirectoryViewModel.swift
//  FeatureChat
//
//  Searching the business directory: text, category, page by page.
//

import Foundation

@MainActor
final class BusinessDirectoryViewModel: ObservableObject {

    @Published var query = ""
    /// The category `code`; empty means all.
    @Published var category = ""
    @Published private(set) var categories: [BusinessCategory] = []
    @Published private(set) var results: [BusinessSummary] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasSearched = false
    @Published var errorMessage: String?

    private let useCases: any BusinessDiscoveryUseCasesProtocol
    /// `nil` once the last page was read.
    private var nextOffset: Int? = 0

    init(useCases: any BusinessDiscoveryUseCasesProtocol) {
        self.useCases = useCases
    }

    var isEmpty: Bool { hasSearched && results.isEmpty && !isLoading && errorMessage == nil }

    /// The category catalog is read when the screen opens, never hard-coded; a failure only
    /// leaves the filter empty.
    func start() async {
        categories = (try? await useCases.categories()) ?? []
        await search()
    }

    /// A new text or category restarts at the first page.
    func search() async {
        nextOffset = 0
        await loadPage(replacing: true)
    }

    func loadMoreIfNeeded(current: BusinessSummary) async {
        guard current.id == results.last?.id, nextOffset != nil, !isLoading else { return }
        await loadPage(replacing: false)
    }

    func dismissError() { errorMessage = nil }

    private func loadPage(replacing: Bool) async {
        guard let offset = nextOffset, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await useCases.search(query: query, category: category, offset: offset)
            results = replacing ? page.items : results + page.items
            nextOffset = page.nextOffset
            hasSearched = true
            errorMessage = nil
        } catch {
            if results.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }

    func categoryName(for code: String) -> String {
        categories.first { $0.code == code }?.name ?? code
    }
}
