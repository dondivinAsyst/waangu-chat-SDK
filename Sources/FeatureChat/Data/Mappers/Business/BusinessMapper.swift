//
//  BusinessMapper.swift
//  FeatureChat
//
//  Identity Business DTOs ↔ domain entities.
//

import Foundation

enum BusinessMapper {

    // MARK: - DTO → Domain

    /// A row of "my businesses" or of the directory. Nil when the row has no id.
    static func toDomain(_ dto: BusinessProfileDTO) -> BusinessSummary? {
        guard !dto.id.isEmpty else { return nil }
        return BusinessSummary(
            id: dto.id,
            displayName: dto.displayName ?? "",
            countryCode: dto.countryCode,
            category: dto.category,
            description: dto.description,
            logoURL: dto.logoUrl,
            // Shown only when Identity says so (§3).
            isVerified: dto.verified == true,
            role: dto.membershipRole.map(BusinessRole.init(rawValue:))
        )
    }

    static func profile(_ dto: BusinessProfileDTO) -> BusinessProfile {
        BusinessProfile(
            id: dto.id, displayName: dto.displayName ?? "", legalName: dto.legalName,
            countryCode: dto.countryCode, category: dto.category, description: dto.description,
            phone: dto.phone, email: dto.email, logoURL: dto.logoUrl, coverURL: dto.coverUrl,
            websiteURL: dto.websiteUrl, instagramURL: dto.instagramUrl, isVerified: dto.verified == true,
            isPaused: dto.ownerPaused, storefrontPublished: dto.storefrontPublished,
            directoryListed: dto.directoryListed, platformStatus: dto.status
        )
    }

    static func toDomain(_ dto: BusinessCategoryDTO) -> BusinessCategory? {
        guard !dto.code.isEmpty else { return nil }
        return BusinessCategory(code: dto.code, name: dto.name ?? dto.code, isActive: dto.active ?? true)
    }

    static func toDomain(_ dto: BusinessLocationDTO) -> BusinessLocation? {
        guard !dto.id.isEmpty else { return nil }
        return BusinessLocation(
            id: dto.id, name: dto.name ?? "", countryCode: dto.countryCode, addressLine1: dto.addressLine1,
            city: dto.city, postalCode: dto.postalCode, timezone: dto.timezone,
            isActive: dto.isActive ?? true, hours: dto.hours.flatMap(hours)
        )
    }

    /// Nil when the response carries no timezone: hours without one cannot be read.
    static func hours(_ dto: OpeningHoursDTO) -> OpeningHours? {
        guard let timezone = dto.timezone, !timezone.isEmpty else { return nil }
        return OpeningHours(
            timezone: timezone,
            intervals: (dto.intervals ?? []).map { OpeningInterval(day: $0.day, opensAt: $0.opensAt, closesAt: $0.closesAt) },
            status: dto.status,
            checkedAt: dto.checkedAt
        )
    }

    /// Nil without an id or a user: such a row cannot be acted on.
    static func toDomain(_ dto: BusinessMemberDTO) -> BusinessMember? {
        guard !dto.id.isEmpty, let userId = dto.userId, !userId.isEmpty else { return nil }
        return BusinessMember(id: dto.id, userId: userId, role: BusinessRole(rawValue: dto.role ?? ""),
                              locationId: dto.locationId, createdAt: dto.createdAt)
    }

    static func toDomain(_ dto: BusinessInvitationDTO) -> BusinessInvitation? {
        guard !dto.id.isEmpty, let businessId = dto.businessId, !businessId.isEmpty else { return nil }
        return BusinessInvitation(
            id: dto.id, businessId: businessId, businessName: dto.businessName ?? "",
            role: BusinessRole(rawValue: dto.role ?? ""), locationId: dto.locationId,
            locationName: dto.locationName, recipientId: dto.recipientId,
            status: dto.status ?? "", createdAt: dto.createdAt, expiresAt: dto.expiresAt
        )
    }

    static func toDomain(_ dto: BusinessContactLinkDTO) -> BusinessContactLink {
        BusinessContactLink(chatLink: dto.chatLink, whatsappLink: dto.whatsappLink,
                            qrTarget: dto.qrTarget, qrCodePNG: dto.qrCodePng)
    }

    // MARK: - Domain → request

    /// An empty text is "not set": it is left out of the body instead of sent as `""`.
    private static func set(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    static func request(_ draft: NewBusinessDraft) -> CreateBusinessRequest {
        CreateBusinessRequest(
            displayName: draft.displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            countryCode: draft.countryCode.trimmingCharacters(in: .whitespaces).uppercased(),
            legalName: set(draft.legalName), description: set(draft.description),
            category: set(draft.category), phone: set(draft.phone), email: set(draft.email),
            logoUrl: set(draft.logoURL), coverUrl: set(draft.coverURL),
            websiteUrl: set(draft.websiteURL), instagramUrl: set(draft.instagramURL)
        )
    }

    static func request(_ changes: BusinessProfileChanges) -> UpdateBusinessRequest {
        UpdateBusinessRequest(
            displayName: set(changes.displayName), description: set(changes.description), category: set(changes.category),
            phone: set(changes.phone), email: set(changes.email),
            logoUrl: set(changes.logoURL), coverUrl: set(changes.coverURL),
            websiteUrl: set(changes.websiteURL), instagramUrl: set(changes.instagramURL)
        )
    }

    static func createRequest(_ draft: LocationDraft) -> CreateBusinessLocationRequest {
        CreateBusinessLocationRequest(
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
            countryCode: draft.countryCode.trimmingCharacters(in: .whitespaces).uppercased(),
            addressLine1: set(draft.addressLine1), city: set(draft.city), postalCode: set(draft.postalCode),
            timezone: set(draft.timezone), isActive: draft.isActive
        )
    }

    static func updateRequest(_ draft: LocationDraft) -> UpdateBusinessLocationRequest {
        UpdateBusinessLocationRequest(
            name: set(draft.name), countryCode: set(draft.countryCode)?.uppercased(),
            addressLine1: set(draft.addressLine1), city: set(draft.city), postalCode: set(draft.postalCode),
            timezone: set(draft.timezone), isActive: draft.isActive
        )
    }

    static func request(_ hours: OpeningHours) -> OpeningHoursRequest {
        OpeningHoursRequest(
            timezone: hours.timezone,
            intervals: hours.intervals.map { OpeningIntervalDTO(day: $0.day, opensAt: $0.opensAt, closesAt: $0.closesAt) }
        )
    }
}
