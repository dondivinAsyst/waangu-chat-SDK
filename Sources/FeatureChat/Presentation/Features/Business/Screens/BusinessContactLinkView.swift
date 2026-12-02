//
//  BusinessContactLinkView.swift
//  FeatureChat
//
//  The contact link and QR of a business (design v5 · « Lien de contact »): the QR in a white
//  card, the optional prefilled message (contact-link ?text=), the link, « Copier le lien » and
//  « Partager ». The customer sees the message again, editable, before anything is sent.
//

import SwiftUI
import UIKit
import WaanguSharedUI

struct BusinessContactLinkView: View {

    @StateObject private var viewModel: ContactLinkViewModel
    @State private var toast: String?

    init(viewModel: ContactLinkViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.contactLinkTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)
                Text(BusinessStrings.contactLinkDetail(viewModel.business.displayName))
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
                    .businessRise(0)

                qrCard.businessRise(1)

                VStack(alignment: .leading, spacing: 0) {
                    Text(BusinessStrings.prefilledOptional)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ChatColors.secondaryText)
                        .padding(.horizontal, 4)
                        .padding(.top, 14)
                        .padding(.bottom, 6)
                    TextField(BusinessStrings.prefilledPlaceholder, text: $viewModel.text)
                        .font(.appCallout)
                        .submitLabel(.done)
                        .onSubmit { Task { await viewModel.generate() } }
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.lg, style: .continuous))
                    if viewModel.isTextTooLong {
                        Text(BusinessStrings.characterCount(viewModel.text.count))
                            .font(.system(size: 12.5))
                            .foregroundStyle(AppColors.statusDanger)
                            .padding(.horizontal, 4)
                            .padding(.top, 6)
                    }
                    if let link = viewModel.shareableLink {
                        Text(link)
                            .font(.system(size: 12.5))
                            .foregroundStyle(ChatColors.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                            .padding(.horizontal, 4)
                            .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 16)
                .businessRise(2)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if let link = viewModel.shareableLink {
                GeometryReader { proxy in
                    let unit = (proxy.size.width - 10) / 2.5
                    HStack(spacing: 10) {
                        BusinessSecondaryButton(title: BusinessStrings.copyLink, icon: "doc.on.doc") {
                            UIPasteboard.general.string = link
                            toast = BusinessStrings.linkCopied
                        }
                        .frame(width: unit)
                        ShareLink(item: link) {
                            HStack(spacing: 8) {
                                Image(systemName: "square.and.arrow.up")
                                Text(BusinessStrings.share)
                            }
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Capsule().fill(ChatColors.primary))
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .frame(width: unit * 1.5)
                    }
                }
                .frame(height: 52)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .businessRise(3)
            }
        }
        .overlay { if viewModel.isLoading && viewModel.link == nil { BusinessSkeletonPage(kind: .detail) } }
        .businessNavigationBar()
        .task { if viewModel.link == nil { await viewModel.generate() } }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .businessToast($toast)
        .tint(ChatColors.primary)
    }

    /// White, radius 20, 14 pt inset, the QR centred.
    private var qrCard: some View {
        Group {
            if let image = viewModel.qrImage {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 200, height: 200)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                SkeletonView(width: 200, height: 200, cornerRadius: AppCornerRadius.md)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.4), value: viewModel.qrImage != nil)
    }
}
