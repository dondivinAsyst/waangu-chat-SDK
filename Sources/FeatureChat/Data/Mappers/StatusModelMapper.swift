//
//  StatusModelMapper.swift
//  FeatureChat
//
//  Maps inbound story MQTT / sync payloads to StatusModel.
//

import Foundation

enum StatusModelMapper {

    static func toModel(from dto: InboundStoryCreatedDTO, at: Date = Date()) -> StatusModel? {
        let storyId = dto.resolvedStoryId
        let creatorId = dto.resolvedCreatorId
        guard !storyId.isEmpty, !creatorId.isEmpty else { return nil }

        let mediaType = mapMediaType(dto.resolvedStoryType)
        let parsedFont = parseFont(dto.resolvedFont)
        let postedAt = parseDate(dto.createdAt) ?? at
        let expiresAt = parseDate(dto.expiresAt) ?? postedAt.addingTimeInterval(24 * 60 * 60)

        return StatusModel(
            id: storyId,
            userId: creatorId,
            userName: dto.resolvedCreatorName,
            avatarURL: dto.resolvedCreatorAvatar,
            segmentIndex: dto.segmentIndex ?? 0,
            totalSegments: max(dto.totalSegments ?? 1, 1),
            mediaType: mediaType,
            text: mediaType == .text ? dto.resolvedContent : nil,
            caption: mediaType != .text ? dto.resolvedCaption : nil,
            mediaURL: mediaType != .text ? dto.resolvedContent : nil,
            thumbnailURL: dto.resolvedThumbnail,
            backgroundColor: dto.resolvedBackground,
            fontStyle: parsedFont.text,
            fontWeight: parsedFont.weight ?? nonEmpty(dto.fontWeight),
            postedAt: postedAt,
            expiresAt: expiresAt,
            syncStatus: .synced,
            createdAt: postedAt,
            updatedAt: Date()
        )
    }

    // MARK: - Helpers

    private static func mapMediaType(_ raw: String) -> StatusMediaTypeModel {
        switch raw.uppercased() {
        case "TEXT":  return .text
        case "IMAGE": return .image
        case "VIDEO": return .video
        default:
            return StatusMediaTypeModel(rawValue: raw.lowercased()) ?? .text
        }
    }

    private static func parseFont(_ value: String?) -> (text: String?, weight: String?) {
        guard let value, !value.isEmpty else { return (nil, nil) }
        let parts = value.split(separator: "|", maxSplits: 1).map(String.init)
        if parts.count == 2 {
            return (parts[0], parts[1])
        }
        return (value, nil)
    }

    private static func nonEmpty(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Supports ISO-8601 with up to nanosecond fractional seconds from the story backend.
    private static func parseDate(_ raw: String?) -> Date? {
        LenientISO8601.date(from: raw)
    }
}
