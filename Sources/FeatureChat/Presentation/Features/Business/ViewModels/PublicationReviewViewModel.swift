//
//  PublicationReviewViewModel.swift
//  FeatureChat
//
//  The publication review of one business: pick a place, then show or hide its products in
//  the Waangu storefront.
//

import Foundation

@MainActor
final class PublicationReviewViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var locations: [BusinessLocation] = []
    @Published var selectedLocationId = ""
    @Published private(set) var publications: [CommercePublication] = []
    /// Why the review is not available, as the server wrote it. Empty when it is.
    @Published private(set) var blockers: [String] = []
    @Published private(set) var isUnavailable = false
    @Published private(set) var isLoading = false
    @Published private(set) var workingRefs: Set<String> = []
    @Published var errorMessage: String?

    private let review: any PublicationReviewUseCasesProtocol
    private let spaces: any BusinessSpacesUseCasesProtocol
    private var provider: CommerceProvider?
    /// `nil` once the last page was read.
    private var nextCursor: String?
    private var hasLoadedFirstPage = false

    init(business: BusinessSummary, review: any PublicationReviewUseCasesProtocol,
         spaces: any BusinessSpacesUseCasesProtocol) {
        self.business = business
        self.review = review
        self.spaces = spaces
    }

    /// A member may review with the role the contract names (`OWNER`, `ADMIN`).
    var canReview: Bool { business.role?.allows(.reviewPublications) ?? false }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            switch try await review.reviewProvider() {
            case .unavailable(let reasons):
                isUnavailable = true
                blockers = reasons
                return
            case .available(let found):
                provider = found
                isUnavailable = false
                blockers = []
            }
            locations = try await spaces.locations(businessId: business.id).filter(\.isActive)
            if selectedLocationId.isEmpty || !locations.contains(where: { $0.id == selectedLocationId }) {
                selectedLocationId = locations.first?.id ?? ""
            }
            await reloadPublications()
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// A new place restarts at the first page.
    func selectLocation(_ id: String) async {
        selectedLocationId = id
        await reloadPublications()
    }

    func loadMoreIfNeeded(current: CommercePublication) async {
        guard current.id == publications.last?.id, nextCursor != nil, !isLoading else { return }
        await loadPage(replacing: false)
    }

    func setVisible(_ publication: CommercePublication, visible: Bool) async {
        guard let provider, !workingRefs.contains(publication.id) else { return }
        workingRefs.insert(publication.id)
        defer { workingRefs.remove(publication.id) }
        do {
            let updated = try await review.setVisible(
                businessId: business.id, provider: provider, locationId: selectedLocationId,
                publication: publication, visible: visible)
            if let index = publications.firstIndex(where: { $0.id == publication.id }) {
                publications[index] = updated
            }
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }

    private func reloadPublications() async {
        nextCursor = nil
        publications = []
        hasLoadedFirstPage = false
        guard !selectedLocationId.isEmpty else { return }
        await loadPage(replacing: true)
    }

    private func loadPage(replacing: Bool) async {
        guard let provider, !selectedLocationId.isEmpty else { return }
        let wasLoading = isLoading
        isLoading = true
        defer { isLoading = wasLoading }
        do {
            // The cursor goes back exactly as received, with the same place.
            let page = try await review.publications(
                businessId: business.id, provider: provider, locationId: selectedLocationId,
                cursor: replacing ? nil : nextCursor)
            publications = replacing ? page.items : publications + page.items
            nextCursor = page.nextCursor
            hasLoadedFirstPage = true
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    var isEmpty: Bool { hasLoadedFirstPage && publications.isEmpty && !isLoading }
}
