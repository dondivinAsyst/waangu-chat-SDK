//
//  AppSettingsProtocol.swift
//  AppModules
//
//  Created by Asyst on 3/30/26.
//

import Foundation

// MARK: - AppSettingsProtocol

public protocol AppSettingsProtocol: AnyObject {
    /// No longer stored: the chat session id is the MQTT password, so it lives in the keychain
    /// (the chat token store) and, while the app runs, in `CurrentSessionInfo.sessionId`.
    @available(*, deprecated, message: "Not stored any more: always empty. Read the chat token store, or CurrentSessionInfo.shared.sessionId.")
    var chatSessionID: String { get set }
    var chatSessionExpireDate: Date? { get set }
    var hasChatSessionExpired: Bool { get }
    
    var hasCompletedOnboarding: Bool { get set }
    var lastSeenOnboardingPage: Int { get set }

    var colorScheme: String { get set }
    var languageCode: AppLanguage { get set }
    var pushEnabled: Bool { get set }
    var hapticsEnabled: Bool { get set }

    var isAuthenticated: Bool { get set }
    var currentUserId: String? { get set }
    var currentUserPhone: String? { get set }
    var currentUserName: String? { get set }
    var lastLoginDate: Date? { get set }

    // Chat-specific session properties
    var currentUserAvatar: String? { get set }
    /// The user's own "about" text, shown on their profile.
    var currentUserBio: String? { get set }
    var currentUserFullName: String? { get set }
    var currentUserTenantId: String? { get set }
    var currentUserOrganisationId: String? { get set }
    /// The country the chat login returned. Kept so a restored session, which skips the login,
    /// still sends it (presence, messages) and can create a business.
    var currentUserCountry: String? { get set }
    /// The account type the chat login returned (`typeUser`, e.g. "Merchant"). Kept so a
    /// restored session, which skips the login, still knows whether Business is allowed.
    var currentUserType: String? { get set }

    var debugOverlayEnabled: Bool { get set }
    var forceUpdateOverride: Bool { get set }
    var hasRequestedReview: Bool { get set }
    var sessionCountForReview: Int { get set }

    var lastLaunchedVersion: String? { get set }
    var launchCount: Int { get set }
    var selectedEnvironment: String? { get set }

    func clearSession()
    func incrementLaunchCount()
    
}
