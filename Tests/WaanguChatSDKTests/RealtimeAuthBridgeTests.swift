//
//  RealtimeAuthBridgeTests.swift
//  WaanguChatSDKTests
//
//  SDK plan, step 1.9 — the bridge that gives the realtime connection the chat token. It lived in
//  the Waangu app target without tests.
//

import XCTest
import WaanguCoreKit
@testable import WaanguChatSDK

final class RealtimeAuthBridgeTests: XCTestCase {

    private func bridge(accessValid: Bool, refreshValid: Bool, token: String?) -> RealtimeAuthBridge {
        RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: accessValid, refreshValid: refreshValid, token: token),
            eventBus: EventBus.shared)
    }

    /// A JWT with only an `exp` claim, base64url without padding like real ones.
    private func jwt(exp: Double) -> String {
        func encode(_ object: Any) -> String {
            let data = try! JSONSerialization.data(withJSONObject: object)
            return data.base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        return "\(encode(["alg": "HS256"])).\(encode(["exp": exp])).sig"
    }

    func test_aValidAccessToken_isUsedAsIs_withItsExpiry() async throws {
        let token = jwt(exp: 1_900_000_000)
        let credentials = try await bridge(accessValid: true, refreshValid: true, token: token)
            .realtimeClientNeedsToken()

        XCTAssertEqual(credentials.token, token)
        XCTAssertEqual(credentials.expiresAt, Date(timeIntervalSince1970: 1_900_000_000))
        XCTAssertNil(credentials.userId)
    }

    /// An access token that is not a JWT still connects; the expiry is simply unknown, so the
    /// transport cannot refresh ahead of time.
    func test_aTokenThatIsNotAJWT_connects_withoutAnExpiry() async throws {
        let credentials = try await bridge(accessValid: true, refreshValid: true, token: "opaque-session-id")
            .realtimeClientNeedsToken()

        XCTAssertEqual(credentials.token, "opaque-session-id")
        XCTAssertNil(credentials.expiresAt)
    }

    func test_anExpiredAccessToken_withAValidRefreshToken_asksTheTokenManager() async throws {
        let credentials = try await bridge(accessValid: false, refreshValid: true, token: "refreshed")
            .realtimeClientNeedsToken()

        XCTAssertEqual(credentials.token, "refreshed")
    }

    func test_noValidToken_failsAsAnExpiredSession() async {
        do {
            _ = try await bridge(accessValid: false, refreshValid: false, token: nil).realtimeClientNeedsToken()
            XCTFail("no token must not connect")
        } catch let error as RealtimeError {
            guard case .authenticationFailed(let reason) = error else {
                return XCTFail("wrong error: \(error)")
            }
            XCTAssertTrue(reason.contains("session expired"), reason)
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }

    func test_aValidAccessToken_thatTheManagerCannotReturn_failsAuthentication() async {
        do {
            _ = try await bridge(accessValid: true, refreshValid: true, token: nil).realtimeClientNeedsToken()
            XCTFail("a missing token must not connect")
        } catch let error as RealtimeError {
            guard case .authenticationFailed = error else { return XCTFail("wrong error: \(error)") }
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }

    func test_aRefreshThatReturnsNothing_failsAsARefreshFailure() async {
        do {
            _ = try await bridge(accessValid: false, refreshValid: true, token: nil).realtimeClientNeedsToken()
            XCTFail("a failed refresh must not connect")
        } catch let error as RealtimeError {
            guard case .tokenRefreshFailed = error else { return XCTFail("wrong error: \(error)") }
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }

    // MARK: MQTT username

    func test_theMqttUsername_isTheHostUserId() async throws {
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: true, refreshValid: true, token: "t"),
            eventBus: EventBus.shared,
            userId: "611768bb8b70e0c342bedd7b")

        let credentials = try await bridge.realtimeClientNeedsToken()

        XCTAssertEqual(credentials.userId, "611768bb8b70e0c342bedd7b")
        XCTAssertEqual(credentials.token, "t", "the token stays the password")
    }

    func test_noHostUserId_givesNoMqttUsername() {
        XCTAssertNil(RealtimeAuthBridge.mqttUsername(for: nil))
        XCTAssertNil(RealtimeAuthBridge.mqttUsername(for: "  "))
        XCTAssertEqual(RealtimeAuthBridge.mqttUsername(for: " 42 "), "42")
    }

    func test_refreshesNinetySecondsBeforeExpiry() {
        XCTAssertEqual(bridge(accessValid: true, refreshValid: true, token: "t").tokenRefreshThreshold, 90)
    }

    // MARK: The chat session id is the password

    func test_thePassword_isTheChatSessionId_thatChatLoginReturns() async throws {
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: true, refreshValid: true, token: "session-123"),
            eventBus: EventBus.shared,
            userId: "42")

        let credentials = try await bridge.realtimeClientNeedsToken()

        XCTAssertEqual(credentials.token, "session-123")
        XCTAssertEqual(credentials.userId, "42")
        XCTAssertNil(credentials.expiresAt, "a session id is not a JWT: its expiry is unknown")
    }

    // MARK: The session's saved expiry

    func test_aSessionId_takesItsExpiry_fromTheDateSavedAtChatLogin() async throws {
        let saved = Date(timeIntervalSince1970: 1_900_000_000)
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: true, refreshValid: true, token: "session-123"),
            eventBus: EventBus.shared,
            sessionExpiry: { saved })

        let credentials = try await bridge.realtimeClientNeedsToken()

        XCTAssertEqual(credentials.expiresAt, saved, "MQTT refreshes 90s before this date")
    }

    func test_aJWT_keepsItsOwnExpiry_overTheSavedDate() async throws {
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: true, refreshValid: true, token: jwt(exp: 1_900_000_000)),
            eventBus: EventBus.shared,
            sessionExpiry: { Date(timeIntervalSince1970: 1) })

        let credentials = try await bridge.realtimeClientNeedsToken()

        XCTAssertEqual(credentials.expiresAt, Date(timeIntervalSince1970: 1_900_000_000))
    }

    // MARK: An expired chat session logs in again

    func test_anExpiredSession_logsInToChatAgain_andUsesTheNewSessionId() async throws {
        let logins = LoginCounter()
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: false, refreshValid: false, token: "new-session"),
            eventBus: EventBus.shared,
            userId: "42",
            reauthenticate: { await logins.loggedIn() })

        let credentials = try await bridge.realtimeClientNeedsToken()

        XCTAssertEqual(credentials.token, "new-session")
        let count = await logins.count
        XCTAssertEqual(count, 1)
    }

    func test_aValidSession_doesNotLogInAgain() async throws {
        let logins = LoginCounter()
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: true, refreshValid: true, token: "session"),
            eventBus: EventBus.shared,
            reauthenticate: { await logins.loggedIn() })

        _ = try await bridge.realtimeClientNeedsToken()

        let count = await logins.count
        XCTAssertEqual(count, 0)
    }

    func test_aFailedChatLogin_failsAsAnExpiredSession() async {
        let bridge = RealtimeAuthBridge(
            tokenManager: ScriptedChatTokens(accessValid: false, refreshValid: false, token: "stale"),
            eventBus: EventBus.shared,
            reauthenticate: { false })
        do {
            _ = try await bridge.realtimeClientNeedsToken()
            XCTFail("a failed chat login must not connect")
        } catch let error as RealtimeError {
            guard case .authenticationFailed(let reason) = error else {
                return XCTFail("wrong error: \(error)")
            }
            XCTAssertTrue(reason.contains("session expired"), reason)
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }
}

/// Counts chat logins and reports each one as successful.
private actor LoginCounter {
    private(set) var count = 0
    func loggedIn() -> Bool {
        count += 1
        return true
    }
}
