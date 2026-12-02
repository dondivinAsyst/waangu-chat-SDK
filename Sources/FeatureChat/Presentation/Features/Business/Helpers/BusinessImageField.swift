//
//  BusinessImageField.swift
//  FeatureChat
//
//  The logo or the cover of a business, in a form row: a preview (round logo, wide cover),
//  « Ajouter » or « Changer » opening the photo picker, and a small spinner while the image
//  uploads. The upload itself is `BusinessFormViewModel.upload(_:as:)` (chat upload, then the
//  returned URL is sent with the profile).
//

import PhotosUI
import SwiftUI
import WaanguSharedUI

/// The preview and the picker, without a label: the caller lays out the row.
struct BusinessImageField: View {

    @ObservedObject var viewModel: BusinessFormViewModel
    let kind: BusinessFormViewModel.ImageKind

    @State private var picked: PhotosPickerItem?

    private var url: String? { kind == .logo ? viewModel.logoURL : viewModel.coverURL }

    var body: some View {
        HStack(spacing: 12) {
            BusinessImagePreview(kind: kind, url: url)
            Spacer(minLength: 8)
            if viewModel.uploading == kind {
                ProgressView()
            } else {
                PhotosPicker(selection: $picked, matching: .images) {
                    Text(url == nil ? BusinessStrings.addImage : BusinessStrings.changeImage)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ChatColors.primary)
                }
                .disabled(viewModel.uploading != nil || viewModel.isSaving)
            }
        }
        .onChange(of: picked) { _, item in upload(item) }
    }

    /// Reads the picked photo and hands it to the view model; the picker is reset so the same
    /// photo can be picked again after a failed upload.
    private func upload(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                await viewModel.upload(image, as: kind)
            } else {
                viewModel.errorMessage = BusinessStrings.imageUploadFailed
            }
            picked = nil
        }
    }
}

/// 44 pt round logo or 72 × 44 cover; a pale primary placeholder when there is none.
struct BusinessImagePreview: View {
    let kind: BusinessFormViewModel.ImageKind
    let url: String?

    var body: some View {
        let shape = kind == .logo
            ? AnyShape(Circle())
            : AnyShape(RoundedRectangle(cornerRadius: AppCornerRadius.sm, style: .continuous))
        Group {
            if let url, let link = URL(string: url) {
                AsyncImage(url: link) { $0.resizable().scaledToFill() } placeholder: { ChatColors.primary.opacity(0.12) }
            } else {
                ZStack {
                    ChatColors.primary.opacity(0.12)
                    Image(systemName: kind == .logo ? "storefront" : "photo")
                        .font(.system(size: 15))
                        .foregroundStyle(ChatColors.primary)
                }
            }
        }
        .frame(width: kind == .logo ? 44 : 72, height: 44)
        .clipShape(shape)
        .accessibilityHidden(true)
    }
}
