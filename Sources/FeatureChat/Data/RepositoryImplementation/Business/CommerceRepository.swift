//
//  CommerceRepository.swift
//  FeatureChat
//
//  Remote-backed, no local table: the catalog is the server's, read page by page.
//

import Foundation
import WaanguCoreKit

actor CommerceRepository: CommerceRepositoryProtocol {

    private let remoteDataSource: RemoteCommerceIntegrationDataSourceProtocol
    private let logger: any AppLoggerProtocol

    init(remoteDataSource: RemoteCommerceIntegrationDataSourceProtocol, logger: any AppLoggerProtocol) {
        self.remoteDataSource = remoteDataSource
        self.logger = logger
    }

    func providers() async throws -> [CommerceProvider] {
        try await run("providers") {
            try await remoteDataSource.providers().providers.compactMap(CommerceMapper.toDomain)
        }
    }

    func connection(businessId: String, provider: String) async throws -> CommerceConnection? {
        do {
            return try await run("connection") {
                let dto = try await remoteDataSource.connection(businessId: businessId, provider: provider)
                return CommerceMapper.toDomain(dto, provider: provider)
            }
        } catch BusinessError.unavailable {
            return nil   // 404: no connection to this provider
        }
    }

    func publications(businessId: String, provider: String, locationId: String,
                      limit: Int, cursor: String?) async throws -> BusinessCursorPage<CommercePublication> {
        try await run("publications") {
            let page = try await remoteDataSource.publications(
                businessId: businessId, provider: provider, locationId: locationId, limit: limit, cursor: cursor)
            return BusinessPageMapper.cursorPage(
                items: page.items, nextCursor: page.nextCursor, transform: CommerceMapper.toDomain)
        }
    }

    func setPublicationVisible(businessId: String, provider: String, locationId: String,
                               publicationRef: String, visible: Bool) async throws -> Bool {
        try await run("setPublicationVisible", isWrite: true) {
            let result = try await remoteDataSource.setPublication(
                businessId: businessId, provider: provider, publicationRef: publicationRef,
                PublicationVisibilityRequest(locationId: locationId, visible: visible))
            return result.visible ?? visible
        }
    }

    // MARK: - Buyer catalog

    func products(businessId: String, provider: String, locationId: String, limit: Int,
                  cursor: String?, category: String?) async throws -> BusinessCursorPage<CatalogProduct> {
        try await run("products") {
            let page = try await remoteDataSource.storefrontProducts(
                businessId: businessId, provider: provider, locationId: locationId,
                limit: limit, cursor: cursor, category: category)
            return BusinessPageMapper.cursorPage(
                items: page.items, nextCursor: page.nextCursor, transform: CommerceMapper.toDomain)
        }
    }

    func categories(businessId: String, provider: String, locationId: String) async throws -> [CatalogCategory] {
        try await run("categories") {
            try await remoteDataSource.storefrontCategories(
                businessId: businessId, provider: provider, locationId: locationId)
                .items?.compactMap(CommerceMapper.toDomain) ?? []
        }
    }

    func product(businessId: String, provider: String, locationId: String, productRef: String) async throws -> CatalogProduct {
        try await run("product") {
            let dto = try await remoteDataSource.storefrontProduct(
                businessId: businessId, provider: provider, productRef: productRef, locationId: locationId)
            guard let product = CommerceMapper.toDomain(dto) else {
                throw BusinessError.server(code: nil, message: "product without reference")
            }
            return product
        }
    }

    /// A read sent as `POST`.
    func offers(businessId: String, provider: String, locationId: String, productRefs: [String]) async throws -> [ProductOffer] {
        try await run("offers") {
            try await remoteDataSource.offers(
                businessId: businessId, provider: provider,
                StorefrontOffersRequest(locationId: locationId, productRefs: productRefs))
                .items?.compactMap(CommerceMapper.toDomain) ?? []
        }
    }

    private func run<T>(_ context: String, isWrite: Bool = false, _ operation: () async throws -> T) async throws -> T {
        do {
            return try await operation()
        } catch {
            let mapped = BusinessErrorMapper.map(error, isWrite: isWrite)
            await logger.log("Commerce \(context) failed: \(mapped)", level: .error)
            throw mapped
        }
    }
}
