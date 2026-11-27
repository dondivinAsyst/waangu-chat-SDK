//
//  BusinessProfileSheet.swift
//  FeatureChat
//
//  « Profil de l'entreprise » (design v5 · Home, sheet `kProfile`). Read mode: Nom,
//  Description, Téléphone, E-mail, Site web, Catégorie, then « Fermer » / « Modifier ».
//  Edit mode: the same fields as inputs, then « Annuler » / « Enregistrer ». An empty name is
//  refused with « Le nom de l'entreprise est obligatoire. ». Added to the design: the logo and
//  the cover rows at the top of the edit mode (chat upload, then the URL is sent).
//

import SwiftUI
import WaanguSharedUI

struct BusinessProfileSheet: View {

    @StateObject private var viewModel: BusinessFormViewModel
    /// Logo shown in the header until the profile is read.
    private let fallbackLogoURL: String?
    private let onClose: () -> Void
    private let onSaved: () -> Void

    @State private var isEditing = false

    init(viewModel: BusinessFormViewModel, fallbackLogoURL: String?,
         onClose: @escaping () -> Void, onSaved: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.fallbackLogoURL = fallbackLogoURL
        self.onClose = onClose
        self.onSaved = onSaved
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                Group {
                    if isEditing { editCard } else { readCard }
                }
                .transition(.opacity.combined(with: .offset(y: 14)))
                if viewModel.isPaused {
                    Text(BusinessStrings.pausedEditsBlocked)
                        .font(.system(size: 13))
                        .foregroundStyle(ChatColors.secondaryText)
                        .padding(.horizontal, 4)
                        .padding(.top, 10)
                }
                buttons.padding(.top, 14)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 20)
            .animation(.businessEase(0.38), value: isEditing)
        }
        .scrollDismissesKeyboard(.interactively)
        .task { await viewModel.load() }
        .businessToast($viewModel.errorMessage)
        .tint(ChatColors.primary)
    }

    // MARK: Header

    /// 52 pt logo (radius 15), « Profil de l'entreprise » (20/600) over « Visible sur la vitrine »
    /// or « Modification » (14, grey).
    private var header: some View {
        HStack(spacing: 12) {
            logo
            VStack(alignment: .leading, spacing: 0) {
                Text(BusinessStrings.toolsProfile)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                Text(isEditing ? BusinessStrings.profileEditing : BusinessStrings.profileVisible)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .contentTransition(.opacity)
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 14)
    }

    private var logo: some View {
        Group {
            if let link = (viewModel.logoURL ?? fallbackLogoURL).flatMap(URL.init(string:)) {
                AsyncImage(url: link) { $0.resizable().scaledToFill() } placeholder: { ChatColors.primary.opacity(0.12) }
            } else {
                ZStack {
                    ChatColors.primary.opacity(0.12)
                    Image(systemName: "storefront")
                        .font(.system(size: 20))
                        .foregroundStyle(ChatColors.primary)
                }
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .accessibilityHidden(true)
    }

    // MARK: Cards

    private var readCard: some View {
        card {
            readRow(BusinessStrings.nameLabel, viewModel.displayName)
            BusinessDivider()
            readRow(BusinessStrings.fieldDescription, viewModel.descriptionText)
            BusinessDivider()
            readRow(BusinessStrings.fieldPhone, viewModel.phone)
            BusinessDivider()
            readRow(BusinessStrings.fieldEmail, viewModel.email)
            BusinessDivider()
            readRow(BusinessStrings.fieldWebsite, viewModel.website)
            BusinessDivider()
            readRow(BusinessStrings.fieldCategory,
                    viewModel.category.isEmpty ? "" : viewModel.categoryName(for: viewModel.category))
        }
    }

    private var editCard: some View {
        card {
            if viewModel.canPickImages {
                row(BusinessStrings.fieldLogo) { BusinessImageField(viewModel: viewModel, kind: .logo) }
                BusinessDivider()
                row(BusinessStrings.fieldCover) { BusinessImageField(viewModel: viewModel, kind: .cover) }
                BusinessDivider()
            }
            editRow(BusinessStrings.nameLabel, text: $viewModel.displayName)
                .textInputAutocapitalization(.words)
            BusinessDivider()
            editRow(BusinessStrings.fieldDescription, text: $viewModel.descriptionText)
            BusinessDivider()
            editRow(BusinessStrings.fieldPhone, text: $viewModel.phone)
                .keyboardType(.phonePad)
            BusinessDivider()
            editRow(BusinessStrings.fieldEmail, text: $viewModel.email)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            BusinessDivider()
            editRow(BusinessStrings.fieldWebsite, text: $viewModel.website)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    /// White card, radius 20, rows stacked without gaps.
    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(ChatColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    /// `.srow`: 12/16 padding, 15 pt, a 96 pt grey label column.
    private func row<Value: View>(_ label: String, @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .foregroundStyle(ChatColors.secondaryText)
                .frame(width: 96, alignment: .leading)
            value()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.system(size: 15))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func readRow(_ label: String, _ value: String) -> some View {
        row(label) {
            if viewModel.isLoading {
                SkeletonView(width: 120, height: 14)
            } else {
                Text(value)
                    .foregroundStyle(ChatColors.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func editRow(_ label: String, text: Binding<String>) -> some View {
        row(label) {
            TextField(label, text: text)
                .foregroundStyle(ChatColors.primaryText)
        }
    }

    // MARK: Buttons

    /// Read: « Fermer » / « Modifier ». Edit: « Annuler » / « Enregistrer ».
    private var buttons: some View {
        Group {
            if isEditing {
                BusinessButtonPair(
                    secondary: BusinessSecondaryButton(title: BusinessStrings.cancel, icon: "xmark") {
                        viewModel.discardEdits()
                        isEditing = false
                    },
                    primary: BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark",
                                                   isWorking: viewModel.isSaving) {
                        Task { if await viewModel.submit() { onSaved() } }
                    })
            } else {
                BusinessButtonPair(
                    secondary: BusinessSecondaryButton(title: BusinessStrings.close, icon: "xmark", action: onClose),
                    primary: BusinessPrimaryButton(title: BusinessStrings.editAction, icon: "pencil") {
                        // A paused business refuses edits; the note above says so.
                        guard !viewModel.isLoading, !viewModel.isPaused else { return }
                        isEditing = true
                    })
            }
        }
    }
}
