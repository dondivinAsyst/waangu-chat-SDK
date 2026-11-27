//
//  BusinessVisibilityView.swift
//  FeatureChat
//
//  Publish or withdraw the storefront, list or unlist the business in the directory.
//

import SwiftUI
import WaanguSharedUI

struct BusinessVisibilityView: View {

    @StateObject private var viewModel: BusinessVisibilityViewModel

    init(viewModel: BusinessVisibilityViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            Section {
                state(viewModel.storefrontPublished,
                      on: BusinessStrings.storefrontPublished, off: BusinessStrings.storefrontHidden)
                // Only the action that changes the state (both when it is unknown).
                if viewModel.storefrontPublished != true {
                    Button(BusinessStrings.publish) { Task { await viewModel.setStorefront(published: true) } }
                }
                if viewModel.storefrontPublished != false {
                    Button(BusinessStrings.unpublish, role: .destructive) {
                        Task { await viewModel.setStorefront(published: false) }
                    }
                }
            } header: {
                Text(BusinessStrings.storefrontSection)
            } footer: {
                Text(BusinessStrings.storefrontFooter)
            }

            Section {
                state(viewModel.directoryListed,
                      on: BusinessStrings.directoryListed, off: BusinessStrings.directoryUnlisted)
                if viewModel.directoryListed != true {
                    Button(BusinessStrings.listInDirectory) { Task { await viewModel.setDirectory(listed: true) } }
                }
                if viewModel.directoryListed != false {
                    Button(BusinessStrings.unlistFromDirectory, role: .destructive) {
                        Task { await viewModel.setDirectory(listed: false) }
                    }
                }
            } header: {
                Text(BusinessStrings.directorySection)
            } footer: {
                Text(BusinessStrings.directoryFooter)
            }
        }
        .disabled(viewModel.isWorking)
        .overlay { if viewModel.isWorking { ProgressView() } }
        .task { await viewModel.load() }
        .navigationTitle(BusinessStrings.visibilityTitle)
        .navigationBarTitleDisplayMode(.inline)
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    /// What the server last said, or "unknown" before any action.
    @ViewBuilder
    private func state(_ value: Bool?, on: String, off: String) -> some View {
        switch value {
        case .some(true):
            Label(on, systemImage: "checkmark.circle.fill").foregroundStyle(ChatColors.primary)
        case .some(false):
            Label(off, systemImage: "minus.circle").foregroundStyle(.secondary)
        case .none:
            Text(BusinessStrings.stateUnknown).foregroundStyle(.secondary)
        }
    }
}
