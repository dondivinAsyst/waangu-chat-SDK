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
// Rôle    : Pont entre les tokens de l'hôte (TokenManagerProtocol) et RealtimeKit
//           (RealtimeAuthDelegate).
//
// MQTT login :
//   - username → `chat-<userId de l'hôte>`
//   - password → le token de l'hôte, celui que la connexion au chat envoie en
//     `Authorization: Bearer` — pas le `sessionId` que cette connexion renvoie.
//   - expiresAt décodé depuis le claim JWT `exp` pour le refresh proactif MQTT
//   - le bridge ne rafraîchit pas le token de l'hôte : c'est le client API qui le fait
//     après un 401. Expiré, il échoue ; la reconnexion reprend le nouveau token.

import Foundation
import WaanguCoreKit

// MARK: - RealtimeAuthBridge

public final class RealtimeAuthBridge: RealtimeAuthDelegate, Sendable {

    // MARK: - Dependencies

    /// The host's login tokens: the same store chat login takes its `Bearer` token from.
    private let tokenManager: any TokenManagerProtocol
    private let eventBus: any EventBusProtocol
    /// The MQTT username: `chat-` followed by the host's user id (`WaanguChatConfiguration.userId`).
    /// Must not be `nil`: CocoaMQTT sends the password only alongside a username.
    private let mqttUsername: String?

    // MARK: - Configuration

    /// 90s avant expiration → 3 retries avec backoff (2s→4s→8s)
    /// ont le temps de passer avant l'expiration réelle.
    public let tokenRefreshThreshold: TimeInterval = 90

    // MARK: - Init

    public init(
        tokenManager: any TokenManagerProtocol,
        eventBus: any EventBusProtocol,
        userId: String? = nil
    ) {
        self.tokenManager = tokenManager
        self.eventBus = eventBus
        self.mqttUsername = Self.mqttUsername(for: userId)
    }

    /// `chat-<userId>`, or `nil` when there is no user id.
    static func mqttUsername(for userId: String?) -> String? {
        guard let id = userId?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else {
            return nil
        }
        return "chat-\(id)"
    }

    // MARK: - RealtimeAuthDelegate

    /// Fournit le token de l'hôte pour la connexion/re-auth temps réel.
    ///
    /// Flow :
    ///   1. Access token valide → l'utiliser directement
    ///   2. Access token expiré + refresh token valide → getAccessToken()
    ///      (une implémentation de l'hôte peut rafraîchir en interne)
    ///   3. Aucun token valide → throw ; la reconnexion réessaiera quand l'hôte
    ///      aura un nouveau token
    public func realtimeClientNeedsToken() async throws -> RealtimeCredentials {

        // Cas 1 — access token encore valide.
        if await tokenManager.hasValidAccessToken() {
            guard let token = try await tokenManager.getAccessToken() else {
                throw RealtimeError.authenticationFailed(
                    reason: "Access token is nil despite hasValidAccessToken() = true"
                )
            }
            return makeCredentials(token: token)
        }

        // Cas 2 — access token expiré, refresh token encore valide.
        // getAccessToken() est responsable du refresh interne.
        if await tokenManager.hasValidRefreshToken() {
            guard let token = try await tokenManager.getAccessToken() else {
                throw RealtimeError.tokenRefreshFailed(
                    underlyingReason: "getAccessToken() returned nil after refresh attempt"
                )
            }
            return makeCredentials(token: token)
        }

        // Cas 3 — aucun token valide. Une nouvelle connexion au chat n'y changerait rien :
        // elle serait envoyée avec ce même token expiré.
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

    private func makeCredentials(token: String) -> RealtimeCredentials {
        let expiresAt = Self.jwtExpirationDate(from: token)
        #if DEBUG
        // What MQTT CONNECT will carry. The token is masked: a full one in the logs could be reused.
        print("[RealtimeAuth] MQTT username=\(mqttUsername ?? "nil — CocoaMQTT will send no password")"
              + " password=\(Self.masked(token)) (len \(token.count))"
              + " expiresAt=\(expiresAt.map { "\($0)" } ?? "unknown")")
        #endif
        return RealtimeCredentials(
            token: token,
            userId: mqttUsername,
            expiresAt: expiresAt
        )
    }

    /// The first and last four characters only, e.g. `eyJh…x9Qk`.
    static func masked(_ token: String) -> String {
        guard token.count > 12 else { return "***" }
        return "\(token.prefix(4))…\(token.suffix(4))"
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
