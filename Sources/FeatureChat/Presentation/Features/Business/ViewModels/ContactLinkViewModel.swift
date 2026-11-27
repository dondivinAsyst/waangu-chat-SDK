//
//  ContactLinkViewModel.swift
//  FeatureChat
//
//  The contact link and QR of a business, with the message it carries.
//

import Foundation
import UIKit

@MainActor
final class ContactLinkViewModel: ObservableObject {

    let business: BusinessSummary

    @Published var target: ContactLinkTarget = .chat
    /// The prefilled message the customer sees before sending. At most 200 characters.
    @Published var text = ""
    @Published private(set) var link: BusinessContactLink?
    @Published private(set) var qrImage: UIImage?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let useCases: any BusinessStorefrontUseCasesProtocol

    init(business: BusinessSummary, useCases: any BusinessStorefrontUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    var isTextTooLong: Bool { text.count > businessContactLinkMaxTextLength }

    /// The link to share for the chosen destination, when the server returned one.
    var shareableLink: String? { link?.link(for: target) }

    func generate() async {
        guard !isLoading, !isTextTooLong else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await useCases.contactLink(businessId: business.id, target: target, text: text)
            link = result
            qrImage = QRCodeImage.image(from: result.qrCodePNG)
            errorMessage = nil
        } catch {
            link = nil
            qrImage = nil
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }
}
