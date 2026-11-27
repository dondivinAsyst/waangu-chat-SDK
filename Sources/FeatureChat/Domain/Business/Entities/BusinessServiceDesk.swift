//
//  BusinessServiceDesk.swift
//  FeatureChat
//
//  The customer-service settings the design's « Service client » screens edit, with the fields
//  the contract documents (BUSINESS-06, 07, 08, 09; BUSINESS-19.3 for devices; BUSINESS-06.3
//  for inbox views). Tenant and country are the session's, never sent.
//

import Foundation

/// BUSINESS-07: a quick reply. `content` may hold `{variables}`.
public struct QuickReply: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public var title: String
    public var content: String
    public var shortcut: String?
    public var category: String?

    public init(id: String, title: String, content: String, shortcut: String? = nil, category: String? = nil) {
        self.id = id
        self.title = title
        self.content = content
        self.shortcut = shortcut
        self.category = category
    }
}

/// BUSINESS-07.2: a quick reply rendered with values; what is still missing is listed.
public struct RenderedReply: Equatable, Sendable {
    public let content: String
    public let missingVariables: [String]
}

/// BUSINESS-06.1: a tag of the tenant's catalog. `color` is `#RRGGBB` (max 7).
public struct ConversationTag: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var color: String?
    public var description: String?

    public init(id: String, name: String, color: String? = nil, description: String? = nil) {
        self.id = id
        self.name = name
        self.color = color
        self.description = description
    }
}

/// BUSINESS-08/09: welcome and away messages, sent on the hours of `businessHoursPolicyId`.
public struct AutoMessagesConfig: Equatable, Sendable {
    public var enabled: Bool
    public var welcomeMessage: String
    public var awayMessage: String
    public var businessHoursPolicyId: String?

    public init(enabled: Bool = false, welcomeMessage: String = "", awayMessage: String = "",
                businessHoursPolicyId: String? = nil) {
        self.enabled = enabled
        self.welcomeMessage = welcomeMessage
        self.awayMessage = awayMessage
        self.businessHoursPolicyId = businessHoursPolicyId
    }
}

/// BUSINESS-09: a service-hours policy (Identity « horaire »).
public struct ServiceHours: Identifiable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var timezone: String?
    public var absenceMessage: String
    public var active: Bool
    /// Upper-case day names as the server writes them (`MONDAY` …).
    public var workingDays: [String]

    public init(id: String, name: String, timezone: String? = nil, absenceMessage: String,
                active: Bool, workingDays: [String]) {
        self.id = id
        self.name = name
        self.timezone = timezone
        self.absenceMessage = absenceMessage
        self.active = active
        self.workingDays = workingDays
    }
}

/// BUSINESS-09: a holiday of a service-hours policy.
public struct ServiceHoliday: Identifiable, Equatable, Sendable {
    public let id: String
    /// `yyyy-MM-dd`.
    public let date: String
    public let name: String
}

/// BUSINESS-06.3: an inbox view. System views are read-only.
public struct InboxView: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var description: String?
    public var bucket: String
    public var priority: String?
    public var status: String?
    public let isSystem: Bool

    public init(id: String, name: String, description: String? = nil, bucket: String,
                priority: String? = nil, status: String? = nil, isSystem: Bool = false) {
        self.id = id
        self.name = name
        self.description = description
        self.bucket = bucket
        self.priority = priority
        self.status = status
        self.isSystem = isSystem
    }
}

/// BUSINESS-19.3: one of my devices. There is no delete route.
public struct UserDevice: Identifiable, Equatable, Sendable {
    public let id: String
    public let platform: String?
    public let model: String?
    public let appVersion: String?
    public let city: String?
    public let country: String?
    public let lastSeen: String?
    public let isBlocked: Bool
}
