//
//  BusinessServiceDeskDTOs.swift
//  FeatureChat
//
//  Requests and responses of the customer-service routes, field for field as the contract's
//  OpenAPI extracts write them (BUSINESS-06, 07, 08, 09, 19.3; inbox views 06.3). Every field
//  read is optional: a field the server leaves out must not fail the whole read.
//

import Foundation

// MARK: - Quick replies (Core `/v1/canned-responses`)

struct CannedResponseDTO: Decodable {
    let id: String?
    let title: String?
    let content: String?
    let category: String?
    let shortcut: String?
    let teamId: String?
    let isGlobal: Bool?
}

struct CannedResponseRequest: Encodable {
    let title: String
    let content: String
    let category: String?
    let shortcut: String?
}

struct RenderCannedResponseRequest: Encodable {
    let variables: [String: String]
}

struct RenderedCannedResponseDTO: Decodable {
    let content: String?
    let missingVariables: [String]?
}

// MARK: - Tags (Core `/v1/tags`)

struct TagDTO: Decodable {
    let id: String?
    let name: String?
    let color: String?
    let description: String?
}

struct TagRequest: Encodable {
    let name: String
    let color: String?
    let description: String?
}

// MARK: - Welcome and away messages (Core `/v1/offline-experience/config`)

struct OfflineExperienceDTO: Decodable {
    let enabled: Bool?
    let awayMessage: String?
    let welcomeMessage: String?
    let businessHoursPolicyId: String?
}

/// Only the fields the design edits; the server upserts (POST and PUT behave the same).
struct OfflineExperienceRequest: Encodable {
    let enabled: Bool
    let awayMessage: String
    let welcomeMessage: String
    let businessHoursPolicyId: String?
}

// MARK: - Service hours (Identity `/horaire`)

struct BusinessHoursDTO: Decodable {
    let id: String?
    let name: String?
    let description: String?
    let timezone: String?
    let absenceMessage: String?
    let active: Bool?
    let workingDays: [String]?
}

struct CreateHoraireRequest: Encodable {
    let name: String
    let timezone: String?
    let absenceMessage: String
    let active: Bool
    let workingDays: [String]
}

struct UpdateHoraireRequest: Encodable {
    let id: String
    let name: String
    let timezone: String?
    let absenceMessage: String
    let active: Bool
    let workingDays: [String]
}

struct HolidayDTO: Decodable {
    let id: String?
    let businessHoursId: String?
    let date: String?
    let name: String?
}

struct CreateHolidayRequest: Encodable {
    let businessHoursId: String
    let date: String
    let name: String
}

struct IdRequest: Encodable {
    let id: String
}

// MARK: - Inbox views (Projection `/api/v1/workspace/inbox/views`)

struct InboxViewDTO: Decodable {
    let viewId: String?
    let name: String?
    let description: String?
    let bucket: String?
    let priority: String?
    let status: String?
    let system: Bool?
}

struct InboxViewRequest: Encodable {
    let name: String
    let description: String?
    let bucket: String
    let priority: String?
    let status: String?
}

/// Projection's envelope: `{ success, data, error }`, as for the team inbox.
struct ProjectionEnvelopeDTO<Payload: Decodable>: Decodable {
    let success: Bool?
    let data: Payload?
    let message: String?
}

// MARK: - Devices (Identity `/devices/me`)

struct DeviceDTO: Decodable {
    let id: String?
    let deviceId: String?
    let platform: String?
    let model: String?
    let appVersion: String?
    let city: String?
    let country: String?
    let lastSeen: String?
    let isBlocked: Bool?
}
