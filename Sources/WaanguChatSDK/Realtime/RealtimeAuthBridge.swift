//
//  RealtimeAuthBridge.swift
//  WaanguChatSDK
//
//  Created by Asyst on 6/4/26.
//  Moved from the Waangu app target into WaanguChatSDK (SDK plan, step 1.9).
//

// MARK: - WaanguChatSDK/RealtimeAuthBridge.swift
//
// Module  : WaanguChatSDK (was: App Target)
// Rôle    : Pont entre la session chat (TokenManagerProtocol, espace keychain `.chat`)
//           et RealtimeKit (RealtimeAuthDelegate).
//
// MQTT login :
//   - username → le userId de l'hôte, tel quel
//   - password → le `sessionId` que la connexion au chat renvoie (pas le token de
//     l'hôte qu'elle envoie en `Authorization: Bearer`).
//   - expiresAt : le claim JWT `exp` si le token en est un ; sinon la date d'expiration de la
//     session enregistrée au login chat (`sessionExpiry`)
//   - la session dure 24 h et ne se rafraîchit pas : expirée, le bridge se reconnecte au
//     chat (`reauthenticate`) puis relit le nouveau sessionId.

import Foundation
import WaanguCoreKit

// MARK: - RealtimeAuthBridge

public final class RealtimeAuthBridge: RealtimeAuthDelegate, Sendable {

    // MARK: - Dependencies

    /// The chat session store: chat login saves its `sessionId` here, as the access token.
    private let tokenManager: any TokenManagerProtocol
    private let eventBus: any EventBusProtocol
    /// The MQTT username: the host's user id (`WaanguChatConfiguration.userId`), as is.
    /// Must not be `nil`: CocoaMQTT sends the password only alongside a username.
    private let mqttUsername: String?
    /// Logs in to chat again when the session has run out; `true` once a new session is saved.
    private let reauthenticate: (@Sendable () async -> Bool)?
    /// The session's expiry date, saved at chat login. A session id is not a JWT, so this is
    /// where its `expiresAt` comes from; without it, MQTT cannot refresh ahead of expiry.
    private let sessionExpiry: (@Sendable () async -> Date?)?

    // MARK: - Configuration

    /// 90s avant expiration → 3 retries avec backoff (2s→4s→8s)
    /// ont le temps de passer avant l'expiration réelle.
    public let tokenRefreshThreshold: TimeInterval = 90

    // MARK: - Init

    public init(
        tokenManager: any TokenManagerProtocol,
        eventBus: any EventBusProtocol,
        userId: String? = nil,
        reauthenticate: (@Sendable () async -> Bool)? = nil,
        sessionExpiry: (@Sendable () async -> Date?)? = nil
    ) {
        self.tokenManager = tokenManager
        self.eventBus = eventBus
        self.mqttUsername = Self.mqttUsername(for: userId)
        self.reauthenticate = reauthenticate
        self.sessionExpiry = sessionExpiry
    }

    /// The trimmed user id, or `nil` when there is none.
    static func mqttUsername(for userId: String?) -> String? {
        guard let id = userId?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else {
            return nil
        }
        return id
    }

    // MARK: - RealtimeAuthDelegate

    /// Fournit le sessionId du chat pour la connexion/re-auth temps réel.
    ///
    /// Flow :
    ///   1. Access token valide → l'utiliser directement
    ///   2. Access token expiré + refresh token valide → getAccessToken()
    ///      (une implémentation de l'hôte peut rafraîchir en interne)
    ///   3. Session expirée → nouvelle connexion au chat (`reauthenticate`), puis
    ///      le nouveau sessionId ; sans elle, ou si elle échoue → throw
    public func realtimeClientNeedsToken() async throws -> RealtimeCredentials {

        // Cas 1 — access token encore valide.
        if await tokenManager.hasValidAccessToken() {
            guard let token = try await tokenManager.getAccessToken() else {
                throw RealtimeError.authenticationFailed(
                    reason: "Access token is nil despite hasValidAccessToken() = true"
                )
            }
            return await makeCredentials(token: token)
        }

        // Cas 2 — access token expiré, refresh token encore valide.
        // getAccessToken() est responsable du refresh interne.
        if await tokenManager.hasValidRefreshToken() {
            guard let token = try await tokenManager.getAccessToken() else {
                throw RealtimeError.tokenRefreshFailed(
                    underlyingReason: "getAccessToken() returned nil after refresh attempt"
                )
            }
            return await makeCredentials(token: token)
        }

        // Cas 3 — session expirée : se reconnecter au chat, qui enregistre un nouveau sessionId.
        if let reauthenticate, await reauthenticate() {
            guard let token = try await tokenManager.getAccessToken() else {
                throw RealtimeError.tokenRefreshFailed(
                    underlyingReason: "No session id after chat login"
                )
            }
            return await makeCredentials(token: token)
        }

        throw RealtimeError.authenticationFailed(
            reason: "No valid token available — session expired"
        )
    }

    /// Appelé quand l'auth temps réel échoue définitivement
    /// (tous les retries épuisés, broker rejette systématiquement).
    ///
    /// Émet un événement EventBus pour déclencher le re-login.
    /// FeatureAuth écoute cet événement.
    public func realtimeClientDidFailAuthentication(error: RealtimeError) async {
        #if DEBUG
        print("[App] Realtime auth failed permanently: \(error.localizedDescription)")
        #endif
//        await eventBus.emit(RealtimeAuthFailedEvent(error: error))
    }

    // MARK: - Private

    private func makeCredentials(token: String) async -> RealtimeCredentials {
        let expiresAt: Date?
        if let jwtExpiry = Self.jwtExpirationDate(from: token) {
            expiresAt = jwtExpiry
        } else {
            expiresAt = await sessionExpiry?()
        }
        #if DEBUG
        // Exactly what MQTT CONNECT will carry. Debug builds only: the password is a live session.
        print("[RealtimeAuth] MQTT username=\(mqttUsername ?? "nil — CocoaMQTT will send no password")"
              // Its length only: the password is never printed.
              + " password (len \(token.count))"
              + " expiresAt=\(expiresAt.map { "\($0)" } ?? "unknown")")
        #endif
        return RealtimeCredentials(
            token: token,
            userId: mqttUsername,
            expiresAt: expiresAt
        )
    }


    /// Decodes the `exp` claim from a JWT without verifying the signature.
    private static func jwtExpirationDate(from token: String) -> Date? {
        let segments = token.split(separator: ".")
        guard segments.count >= 2 else { return nil }

        var base64 = String(segments[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let pad = 4 - base64.count % 4
        if pad < 4 {
            base64.append(String(repeating: "=", count: pad))
        }

        guard
            let data = Data(base64Encoded: base64),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return nil
        }

        let exp: TimeInterval?
        if let value = json["exp"] as? TimeInterval {
            exp = value
        } else if let value = json["exp"] as? Int {
            exp = TimeInterval(value)
        } else if let value = json["exp"] as? Double {
            exp = value
        } else {
            exp = nil
        }

        guard let exp else { return nil }
        return Date(timeIntervalSince1970: exp)
    }
}

// MARK: - RealtimeAuthFailedEvent

/// Événement émis quand l'auth temps réel échoue définitivement.
/// FeatureAuth écoute cet événement et redirige vers l'écran de login.
public struct RealtimeAuthFailedEvent: Sendable {
    public let error: RealtimeError
    public let timestamp: Date = Date()

    public init(error: RealtimeError) {
        self.error = error
    }
}
