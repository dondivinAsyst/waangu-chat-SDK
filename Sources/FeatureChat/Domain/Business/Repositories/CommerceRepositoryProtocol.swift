//
//  CommerceRepositoryProtocol.swift
//  FeatureChat
//
//  Commerce catalog data as the domain sees it (Integration). Failures are `BusinessError`.
//  Grows with the phases that read the catalog.
//

import Foundation

protocol CommerceRepositoryProtocol: Sendable {

    func providers() async throws -> [CommerceProvider]

    /// The connection to one provider, or nil when there is none (`404`).
    func connection(businessId: String, provider: String) async throws -> CommerceConnection?

    func publications(businessId: String, provider: String, locationId: String,
                      limit: Int, cursor: String?) async throws -> BusinessCursorPage<CommercePublication>

    /// - Returns: the visibility the server now holds.
    func setPublicationVisible(businessId: String, provider: String, locationId: String,
                               publicationRef: String, visible: Bool) async throws -> Bool

    // MARK: Buyer catalog

    func products(businessId: String, provider: String, locationId: String, limit: Int,
                  cursor: String?, category: String?) async throws -> BusinessCursorPage<CatalogProduct>
    func categories(businessId: String, provider: String, locationId: String) async throws -> [CatalogCategory]
    func product(businessId: String, provider: String, locationId: String, productRef: String) async throws -> CatalogProduct
    func offers(businessId: String, provider: String, locationId: String, productRefs: [String]) async throws -> [ProductOffer]
}
