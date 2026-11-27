//
//  InboxViewsViewModel.swift
//  FeatureChat
//
//  « Vues » of the inbox (design v5 · S7, BUSINESS-06.3): the ready-made views (locked) and my
//  own, with a name, a bucket, a status and a priority.
//

import Foundation

@MainActor
final class InboxViewsViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var views: [InboxView] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var notice: String?

    private let useCases: any BusinessServiceDeskUseCasesProtocol

    init(business: BusinessSummary, useCases: any BusinessServiceDeskUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    var systemViews: [InboxView] { views.filter(\.isSystem) }
    var myViews: [InboxView] { views.filter { !$0.isSystem } }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            views = try await useCases.inboxViews()
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func save(_ view: InboxView, isNew: Bool) async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            let saved = try await useCases.saveInboxView(view, isNew: isNew)
            if let index = views.firstIndex(where: { $0.id == saved.id }) { views[index] = saved } else { views.append(saved) }
            return true
        } catch {
            notice = BusinessStrings.message(for: error)
            return false
        }
    }

    func delete(_ view: InboxView) async -> Bool {
        do {
            try await useCases.deleteInboxView(id: view.id)
            views.removeAll { $0.id == view.id }
            return true
        } catch {
            notice = BusinessStrings.message(for: error)
            return false
        }
    }
}
