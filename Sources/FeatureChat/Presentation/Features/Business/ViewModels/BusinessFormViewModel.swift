//
//  BusinessFormViewModel.swift
//  FeatureChat
//
//  The business form, for a new business and for editing the profile of an existing one.
//

import Foundation
import UIKit

@MainActor
final class BusinessFormViewModel: ObservableObject {

    enum Mode: Equatable {
        case create
        case edit(businessId: String)
    }

    let mode: Mode

    // Fields. Text is kept as typed; the mapper trims and drops the empty ones.
    @Published var displayName = ""
    @Published var legalName = ""
    @Published var countryCode = ""
    @Published var category = ""
    @Published var descriptionText = ""
    @Published var phone = ""
    @Published var email = ""
    @Published var website = ""
    @Published var instagram = ""
    /// Links of the uploaded images; set by `upload(_:as:)`, sent with the form.
    @Published private(set) var logoURL: String?
    @Published private(set) var coverURL: String?
    /// The image being uploaded, if any; saving waits for it.
    @Published private(set) var uploading: ImageKind?

    @Published private(set) var categories: [BusinessCategory] = []
    @Published private(set) var isLoading = false
    /// The business is paused: the server refuses edits until it is resumed.
    @Published private(set) var isPaused = false
    @Published private(set) var isSaving = false
    @Published var errorMessage: String?

    enum ImageKind: Equatable { case logo, cover }

    private let useCases: any BusinessSpacesUseCasesProtocol
    /// The profile as last loaded or saved; « Annuler » goes back to it.
    private var savedProfile: BusinessProfile?
    /// The chat media upload (same as a group photo); `nil` hides the image pickers.
    private let uploadFile: (any UploadFileUseCaseProtocol)?

    init(mode: Mode, useCases: any BusinessSpacesUseCasesProtocol, defaultCountryCode: String = "",
         uploadFile: (any UploadFileUseCaseProtocol)? = nil) {
        self.mode = mode
        self.useCases = useCases
        self.uploadFile = uploadFile
        if mode == .create { countryCode = defaultCountryCode }
    }

    var canPickImages: Bool { uploadFile != nil }

    var isCreating: Bool { mode == .create }

    var canSubmit: Bool {
        guard !isSaving, !isLoading, uploading == nil else { return false }
        if !isCreating, isPaused { return false }
        if isCreating {
            return !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && countryCode.trimmingCharacters(in: .whitespaces).count == 2
        }
        return true
    }

    /// Reads the category catalog when the form opens (never hard-coded), then the
    /// profile when editing. A category already on the business stays selectable even
    /// if it was deactivated since: it is kept, not dropped.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            categories = try await useCases.categories()
            if case .edit(let businessId) = mode {
                apply(try await useCases.profile(businessId: businessId))
            }
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// - Returns: `true` when the business was created or saved.
    func submit() async -> Bool {
        guard canSubmit else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            switch mode {
            case .create:
                try await useCases.createBusiness(NewBusinessDraft(
                    displayName: displayName, countryCode: countryCode, legalName: legalName,
                    category: category, description: descriptionText, phone: phone, email: email,
                    websiteURL: website, instagramURL: instagram, logoURL: logoURL, coverURL: coverURL))
            case .edit(let businessId):
                guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    errorMessage = BusinessStrings.businessNameRequired
                    return false
                }
                try await useCases.updateProfile(businessId: businessId, changes: BusinessProfileChanges(
                    displayName: displayName, category: category, description: descriptionText, phone: phone, email: email,
                    websiteURL: website, instagramURL: instagram, logoURL: logoURL, coverURL: coverURL))
            }
            errorMessage = nil
            return true
        } catch BusinessError.forbidden where isCreating {
            // Only a merchant account creates a business.
            errorMessage = BusinessStrings.merchantOnly
            return false
        } catch {
            errorMessage = BusinessStrings.message(for: error)
            return false
        }
    }

    func dismissError() { errorMessage = nil }

    /// Drops what was typed since the last load or save (« Annuler » of the profile sheet).
    func discardEdits() {
        if let savedProfile { apply(savedProfile) }
        errorMessage = nil
    }

    /// Uploads a picked image (downscaled and JPEG-encoded first, like a group photo) and keeps
    /// its link for the next save. On failure the previous image stays.
    func upload(_ image: UIImage, as kind: ImageKind) async {
        guard let uploadFile, uploading == nil else { return }
        uploading = kind
        defer { uploading = nil }
        let data = kind == .logo
            ? ChatImageSendEncoder.encodeAvatar(image)
            : ChatImageSendEncoder.encode(image, useHD: false)
        let name = kind == .logo ? "business_logo" : "business_cover"
        let request = FileUploadRequest(fileName: "\(name)_\(UUID().uuidString.lowercased()).jpg",
                                        fileType: "image", fileSize: data.count, folder: .profilePicture)
        switch await uploadFile.execute(for: request, fileData: data) {
        case .success(let url):
            if kind == .logo { logoURL = url } else { coverURL = url }
        case .failure:
            errorMessage = BusinessStrings.imageUploadFailed
        }
    }

    /// The label of a category code, or the code itself when the catalog does not list it.
    func categoryName(for code: String) -> String {
        categories.first { $0.code == code }?.name ?? code
    }

    private func apply(_ profile: BusinessProfile) {
        savedProfile = profile
        displayName = profile.displayName
        legalName = profile.legalName ?? ""
        countryCode = profile.countryCode ?? ""
        category = profile.category ?? ""
        descriptionText = profile.description ?? ""
        phone = profile.phone ?? ""
        email = profile.email ?? ""
        website = profile.websiteURL ?? ""
        instagram = profile.instagramURL ?? ""
        logoURL = profile.logoURL
        coverURL = profile.coverURL
        isPaused = profile.isPaused ?? false
    }
}
