//
//  ShareToConversationView.swift
//  FeatureChat
//
//  « Partager » (design v5 · S8): « Quoi » (the storefront or a product), « À qui » (a
//  conversation the business is part of), a note, and « Envoyer à … ».
//

import SwiftUI
import WaanguSharedUI

struct ShareToConversationView: View {

    @StateObject private var viewModel: ShareToConversationViewModel
    private let makeCatalogViewModel: (BusinessLocation) -> CatalogViewModel

    /// nil = the storefront.
    @State private var product: CatalogProduct?
    @State private var provider: CommerceProvider?
    @State private var conversationId: String?
    @State private var toast: String?

    init(viewModel: ShareToConversationViewModel, makeCatalogViewModel: @escaping (BusinessLocation) -> CatalogViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.makeCatalogViewModel = makeCatalogViewModel
    }

    private var chosen: DiscussionChatItem? {
        viewModel.conversations.first { $0.conversationId == conversationId }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.shareTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)

                BusinessSectionTitle(title: BusinessStrings.shareWhat).businessRise(1)
                BusinessRowsCard {
                    radioRow(isOn: product == nil, action: { product = nil }) {
                        thumb(systemImage: "storefront")
                    } label: {
                        rowText(BusinessStrings.theStorefront, BusinessStrings.theWholeShop)
                    }
                    if let location = viewModel.firstLocation {
                        ShareProducts(viewModel: makeCatalogViewModel(location), selection: $product, provider: $provider) {
                            product, isOn, pick in
                            BusinessDivider()
                            radioRow(isOn: isOn, action: pick) {
                                productThumb(product)
                            } label: {
                                rowText(product.title, nil)
                            }
                        }
                    }
                }
                .businessRise(1)

                BusinessSectionTitle(title: BusinessStrings.shareToWhom).businessRise(2)
                BusinessRowsCard {
                    if viewModel.conversations.isEmpty && !viewModel.isLoading {
                        BusinessEmptyText(text: BusinessStrings.noBusinessConversations)
                    }
                    ForEach(Array(viewModel.conversations.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { BusinessDivider() }
                        radioRow(isOn: conversationId == item.conversationId, action: { conversationId = item.conversationId }) {
                            BusinessInitials(name: name(of: item))
                        } label: {
                            rowText(name(of: item), item.lastMessage.message.text)
                        }
                    }
                }
                .businessRise(2)

                BusinessNote(text: BusinessStrings.shareNote).businessRise(3)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            BusinessPrimaryButton(
                title: chosen.map { BusinessStrings.sendTo(name(of: $0)) } ?? BusinessStrings.pickConversation,
                icon: "paperplane", isWorking: viewModel.isSending) {
                    guard let conversationId else { return }
                    Task { _ = await viewModel.share(product: product, provider: provider, conversationId: conversationId) }
                }
                .disabled(conversationId == nil || provider == nil)
                .opacity(conversationId == nil ? 0.5 : 1)
                .shadow(color: ChatColors.primary.opacity(0.28), radius: 8, y: 6)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .overlay { if viewModel.isLoading && viewModel.conversations.isEmpty { BusinessSkeletonPage(kind: .list(rows: 6)) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .onChange(of: viewModel.sentNotice) { _, notice in
            if let notice { toast = notice; viewModel.dismissNotice() }
        }
        .onChange(of: viewModel.errorMessage) { _, message in
            if let message { toast = message; viewModel.dismissError() }
        }
        .businessToast($toast)
        .tint(ChatColors.primary)
    }

    private func name(of item: DiscussionChatItem) -> String {
        let contact = item.contact
        return [contact?.userName, contact?.phone].compactMap { $0 }.first { !$0.isEmpty } ?? item.conversationId
    }

    private func rowText(_ title: String, _ subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.appCallout).foregroundStyle(ChatColors.primaryText).lineLimit(1)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle).font(.appFootnote).foregroundStyle(ChatColors.secondaryText).lineLimit(1)
            }
        }
    }

    private func thumb(systemImage: String) -> some View {
        Image(systemName: systemImage)
            .foregroundStyle(ChatColors.primary)
            .frame(width: 40, height: 40)
            .background(ChatColors.primary.opacity(0.14), in: RoundedRectangle(cornerRadius: AppCornerRadius.md, style: .continuous))
    }

    private func productThumb(_ product: CatalogProduct) -> some View {
        Group {
            if let url = (product.imageURL ?? product.media.first?.url).flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { ChatColors.primary.opacity(0.14) }
            } else {
                ChatColors.primary.opacity(0.14).overlay(Image(systemName: "shippingbox").foregroundStyle(ChatColors.primary))
            }
        }
        .frame(width: 40, height: 40)
        .clipShape(RoundedRectangle(cornerRadius: AppCornerRadius.md, style: .continuous))
    }

    /// A `.row` with a radio dot on the right (`role="radio"`).
    private func radioRow<Leading: View, Label: View>(isOn: Bool, action: @escaping () -> Void,
                                                      @ViewBuilder leading: () -> Leading,
                                                      @ViewBuilder label: () -> Label) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                leading()
                label()
                Spacer(minLength: 8)
                Circle()
                    .strokeBorder(isOn ? ChatColors.primary : AppColors.chipBorder, lineWidth: isOn ? 7 : 2)
                    .frame(width: 22, height: 22)
                    .animation(.businessEase(0.28), value: isOn)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The first place's products as rows; it also hands the provider up, which a share needs.
private struct ShareProducts<Row: View>: View {
    @StateObject private var viewModel: CatalogViewModel
    @Binding var selection: CatalogProduct?
    @Binding var provider: CommerceProvider?
    let row: (CatalogProduct, Bool, @escaping () -> Void) -> Row

    init(viewModel: CatalogViewModel, selection: Binding<CatalogProduct?>, provider: Binding<CommerceProvider?>,
         @ViewBuilder row: @escaping (CatalogProduct, Bool, @escaping () -> Void) -> Row) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _selection = selection
        _provider = provider
        self.row = row
    }

    var body: some View {
        ForEach(viewModel.products) { product in
            row(product, selection?.productRef == product.productRef) { selection = product }
        }
        .task {
            await viewModel.load()
            provider = viewModel.provider
        }
        .onChange(of: viewModel.provider) { _, value in provider = value }
    }
}
