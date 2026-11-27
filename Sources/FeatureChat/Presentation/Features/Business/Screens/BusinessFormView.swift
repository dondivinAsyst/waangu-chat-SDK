//
//  BusinessFormView.swift
//  FeatureChat
//
//  Create a business, or edit the profile of one.
//

import SwiftUI
import WaanguSharedUI

struct BusinessFormView: View {

    @StateObject private var viewModel: BusinessFormViewModel
    private let onDone: () -> Void

    init(viewModel: BusinessFormViewModel, onDone: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onDone = onDone
    }

    var body: some View {
        Form {
            if viewModel.isPaused {
                Section { Label(BusinessStrings.pausedEditsBlocked, systemImage: "pause.circle") }
            }
            Section {
                if viewModel.isCreating {
                    TextField(BusinessStrings.fieldDisplayName, text: $viewModel.displayName)
                        .textInputAutocapitalization(.words)
                    TextField(BusinessStrings.fieldLegalName, text: $viewModel.legalName)
                        .textInputAutocapitalization(.words)
                    TextField(BusinessStrings.fieldCountry, text: $viewModel.countryCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                } else {
                    // Not editable here: identity fields are fixed once created.
                    LabeledContent(BusinessStrings.fieldDisplayName, value: viewModel.displayName)
                    LabeledContent(BusinessStrings.fieldCountry, value: viewModel.countryCode)
                }
                categoryPicker
            }

            if viewModel.canPickImages {
                Section {
                    LabeledContent(BusinessStrings.fieldLogo) { BusinessImageField(viewModel: viewModel, kind: .logo) }
                    LabeledContent(BusinessStrings.fieldCover) { BusinessImageField(viewModel: viewModel, kind: .cover) }
                } header: {
                    Text(BusinessStrings.imagesSection)
                } footer: {
                    Text(BusinessStrings.imagesFooter)
                }
                .disabled(viewModel.isPaused)
            }

            Section {
                TextField(BusinessStrings.fieldDescription, text: $viewModel.descriptionText, axis: .vertical)
                    .lineLimit(3...6)
                TextField(BusinessStrings.fieldPhone, text: $viewModel.phone)
                    .keyboardType(.phonePad)
                TextField(BusinessStrings.fieldEmail, text: $viewModel.email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField(BusinessStrings.fieldWebsite, text: $viewModel.website)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField(BusinessStrings.fieldInstagram, text: $viewModel.instagram)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .navigationTitle(viewModel.isCreating ? BusinessStrings.createBusiness : BusinessStrings.profileTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.isCreating {
                ToolbarItem(placement: .cancellationAction) {
                    Button(BusinessStrings.cancel) { onDone() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(viewModel.isCreating ? BusinessStrings.create : BusinessStrings.save) {
                    Task { if await viewModel.submit() { onDone() } }
                }
                .disabled(!viewModel.canSubmit)
            }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .list(rows: 7), showsHeader: false) } else if viewModel.isSaving { ProgressView() } }
        .task { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: errorBinding) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    /// The category is stored as its `code`; the catalog gives the label. A code the
    /// catalog no longer offers stays in the list so editing does not silently change it.
    private var categoryPicker: some View {
        Picker(BusinessStrings.fieldCategory, selection: $viewModel.category) {
            Text(BusinessStrings.none).tag("")
            if !viewModel.category.isEmpty, !viewModel.categories.contains(where: { $0.code == viewModel.category }) {
                Text(viewModel.categoryName(for: viewModel.category)).tag(viewModel.category)
            }
            ForEach(viewModel.categories) { category in
                Text(category.name).tag(category.code)
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
    }
}
