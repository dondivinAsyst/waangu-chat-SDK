//
//  InboxViewsView.swift
//  FeatureChat
//
//  « Vues » of the inbox (design v5 · S7): the ready-made views, locked; my views, each opening
//  an editor; « Nouvelle vue » at the bottom.
//

import SwiftUI
import WaanguSharedUI

struct InboxViewsView: View {

    @StateObject private var viewModel: InboxViewsViewModel
    @State private var edited: Edited?

    struct Edited: Identifiable { var view: InboxView; let isNew: Bool; var id: String { view.id } }

    init(viewModel: InboxViewsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: BusinessStrings.teamInboxTitle, title: BusinessStrings.viewsTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)
                BusinessSectionTitle(title: BusinessStrings.readyViews).businessRise(1)
                BusinessRowsCard {
                    ForEach(Array(viewModel.systemViews.enumerated()), id: \.element.id) { index, view in
                        if index > 0 { BusinessDivider() }
                        BusinessRow(title: view.name, subtitle: view.description, showsChevron: false)
                    }
                }
                .businessRise(1)
                BusinessSectionTitle(title: BusinessStrings.myViewsCount(viewModel.myViews.count)).businessRise(2)
                BusinessRowsCard {
                    if viewModel.myViews.isEmpty && !viewModel.isLoading { BusinessEmptyText(text: BusinessStrings.noPersonalView) }
                    ForEach(Array(viewModel.myViews.enumerated()), id: \.element.id) { index, view in
                        if index > 0 { BusinessDivider() }
                        BusinessRowButton(title: view.name, subtitle: view.description ?? view.bucket) {
                            edited = Edited(view: view, isNew: false)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(.businessEase(0.45), value: viewModel.myViews.map(\.id))
                .businessRise(2)
                BusinessNote(text: BusinessStrings.viewsNote).businessRise(3)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            BusinessPrimaryButton(title: BusinessStrings.newView, icon: "plus") {
                edited = Edited(view: InboxView(id: UUID().uuidString.lowercased(), name: "", bucket: ""), isNew: true)
            }
            .shadow(color: ChatColors.primary.opacity(0.28), radius: 8, y: 6)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .overlay { if viewModel.isLoading && viewModel.views.isEmpty { BusinessSkeletonPage(kind: .list(rows: 4)) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(item: $edited) { item in
            ViewEditor(viewModel: viewModel, view: item.view, isNew: item.isNew) { edited = nil }
                .businessSheetStyle([.large])
        }
        .businessToast($viewModel.notice)
        .tint(ChatColors.primary)
    }
}

private struct ViewEditor: View {
    @ObservedObject var viewModel: InboxViewsViewModel
    @State var view: InboxView
    let isNew: Bool
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(isNew ? BusinessStrings.newView : view.name).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4)
                BusinessFieldLabel(text: BusinessStrings.tagName)
                BusinessTextField(placeholder: BusinessStrings.tagName, text: $view.name)
                BusinessFieldLabel(text: BusinessStrings.tagDescription)
                BusinessTextField(placeholder: BusinessStrings.tagDescription,
                                  text: Binding(get: { view.description ?? "" }, set: { view.description = $0.isEmpty ? nil : $0 }))
                BusinessFieldLabel(text: BusinessStrings.viewBucket)
                BusinessTextField(placeholder: BusinessStrings.viewBucket, text: $view.bucket)
                BusinessFieldLabel(text: BusinessStrings.viewStatus)
                BusinessTextField(placeholder: BusinessStrings.viewStatus,
                                  text: Binding(get: { view.status ?? "" }, set: { view.status = $0.isEmpty ? nil : $0 }))
                BusinessFieldLabel(text: BusinessStrings.viewPriority)
                BusinessTextField(placeholder: BusinessStrings.viewPriority,
                                  text: Binding(get: { view.priority ?? "" }, set: { view.priority = $0.isEmpty ? nil : $0 }))
                HStack(spacing: 10) {
                    if !isNew {
                        BusinessSecondaryButton(title: BusinessStrings.delete, icon: "trash", tint: AppColors.statusDanger) {
                            Task { if await viewModel.delete(view) { onDone() } }
                        }
                    }
                    BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark", isWorking: viewModel.isSaving) {
                        Task { if await viewModel.save(view, isNew: isNew) { onDone() } }
                    }
                }
                .disabled(view.name.trimmingCharacters(in: .whitespaces).isEmpty || view.bucket.isEmpty)
                .padding(.top, 18)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 30)
        }
    }
}
