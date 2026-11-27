//
//  BusinessShareActionsViewModel.swift
//  FeatureChat
//
//  Sharing one product or the whole catalog of a place into a conversation.
//

import Foundation
import WaanguCoreKit

@MainActor
final class BusinessShareActionsViewModel: ObservableObject {

    let conversationId: String
    let business: BusinessSummary
    let location: BusinessLocation

    @Published var catalogText = BusinessStrings.defaultCatalogText
    @Published private(set) var workingKey: String?
    @Published private(set) var notice: String?
    @Published var errorMessage: String?

    private let sharing: any BusinessSharingUseCasesProtocol
    /// The `codeMessage` of each share still unconfirmed. A retry after an uncertain failure
    /// reuses it, so the server sees one share, not two; it is dropped once the share succeeded.
    private var pendingCodes: [String: String] = [:]

    init(conversationId: String, business: BusinessSummary, location: BusinessLocation,
         sharing: any BusinessSharingUseCasesProtocol) {
        self.conversationId = conversationId
        self.business = business
        self.location = location
        self.sharing = sharing
    }

    func shareProduct(_ product: CatalogProduct, provider: CommerceProvider) async {
        let key = "product:\(product.productRef)"
        await run(key) { code in
            try await self.sharing.shareProduct(
                conversationId: self.conversationId, business: self.business, location: self.location,
                provider: provider, product: product, codeMessage: code)
        }
    }

    func shareCatalog(provider: CommerceProvider) async {
        await run("storefront") { code in
            try await self.sharing.shareStorefront(
                conversationId: self.conversationId, business: self.business, location: self.location,
                provider: provider, text: self.catalogText, codeMessage: code)
        }
    }

    func dismissError() { errorMessage = nil }
    func dismissNotice() { notice = nil }

    private func run(_ key: String, _ action: (String) async throws -> Void) async {
        guard workingKey == nil else { return }
        workingKey = key
        defer { workingKey = nil }
        let code = pendingCodes[key] ?? UUID().lowercasedString
        pendingCodes[key] = code
        do {
            try await action(code)
            pendingCodes[key] = nil
            notice = BusinessStrings.shared
            errorMessage = nil
        } catch let error as BusinessError {
            // A refusal is final: the next try is a new share. Anything that may have reached
            // the server keeps its code.
            switch error {
            case .invalidInput, .forbidden, .refused, .unavailable: pendingCodes[key] = nil
            default: break
            }
            errorMessage = BusinessStrings.message(for: error)
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }
}
