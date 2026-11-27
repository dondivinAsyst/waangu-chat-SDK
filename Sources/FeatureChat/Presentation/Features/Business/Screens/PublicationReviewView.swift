//
//  PublicationReviewView.swift
//  FeatureChat
//
//  Show or hide the products of a place in the Waangu storefront.
//

import SwiftUI
import WaanguSharedUI

struct PublicationReviewView: View {

    @StateObject private var viewModel: PublicationReviewViewModel

    init(viewModel: PublicationReviewViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            if viewModel.isUnavailable {
                Section {
                    Text(BusinessStrings.reviewUnavailable).foregroundStyle(.secondary)
                    ForEach(viewModel.blockers, id: \.self) { Text($0).font(.footnote) }
                }
            } else {
                if viewModel.locations.count > 1 {
                    Section {
                        Picker(BusinessStrings.fieldLocation, selection: Binding(
                            get: { viewModel.selectedLocationId },
                            set: { id in Task { await viewModel.selectLocation(id) } })
                        ) {
                            ForEach(viewModel.locations) { Text($0.name).tag($0.id) }
                        }
                    }
                }
                Section {
                    ForEach(viewModel.publications) { publication in
                        row(publication)
                            .task { await viewModel.loadMoreIfNeeded(current: publication) }
                    }
                } footer: {
                    Text(BusinessStrings.reviewFooter)
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.publications.isEmpty {
                BusinessSkeletonPage(kind: .list(), showsHeader: false)
            } else if viewModel.isEmpty {
                ContentUnavailableView(BusinessStrings.reviewEmpty, systemImage: "shippingbox")
            }
        }
        .navigationTitle(BusinessStrings.reviewTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    private func row(_ publication: CommercePublication) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(publication.title).font(.headline)
                Text(publication.isVisible ? BusinessStrings.visible : BusinessStrings.hidden)
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            if viewModel.workingRefs.contains(publication.id) {
                ProgressView()
            } else if viewModel.canReview {
                Toggle("", isOn: Binding(
                    get: { publication.isVisible },
                    set: { value in Task { await viewModel.setVisible(publication, visible: value) } })
                )
                .labelsHidden()
                .tint(ChatColors.primary)
            }
        }
    }
}
