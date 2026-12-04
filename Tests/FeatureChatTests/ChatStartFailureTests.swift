//
//  ChatStartFailureTests.swift
//  FeatureChatTests
//
//  Opening chat when signing in fails: the message names the real cause (offline or server),
//  a user with saved conversations reads them instead of a blocking error, and the chat list
//  title says "Connecting…" or "Waiting for network" while chat is not live.
//

import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

@MainActor
final class ChatStartFailureTests: XCTestCase {

    // MARK: - Fixtures

    private func freshDefaults() -> UserDefaults {
        let suite = "ChatStartFailureTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
        return defaults
    }

    private func viewModel(
        auth: ScriptedAuth,
        session: ScriptedSession = ScriptedSession(),
        online: Bool? = true,
        loginIdentifier: String? = "host-user",
        defaults: UserDefaults,
        bus: RecordingBus = RecordingBus(),
        retryDelays: [TimeInterval] = [0.05]
    ) -> ChatAuthInitViewModel {
        ChatAuthInitViewModel(
            authUseCases: auth,
            currentSessionUseCase: session,
            eventBus: bus,
            discussionRepository: RecordingDiscussionRepository(),
            networkMonitor: online.map(FixedNetwork.init(online:)),
            loginIdentifier: loginIdentifier,
            defaults: defaults,
            backgroundRetryDelays: retryDelays)
    }

    // MARK: - The message names the cause

    func test_offline_saysCheckYourConnection() async {
        let vm = viewModel(auth: ScriptedAuth([nil]), online: false, defaults: freshDefaults())
        await vm.authenticate()
        XCTAssertEqual(vm.authState, .failed)
        XCTAssertEqual(vm.failure, .network)
    }

    func test_onlineButSignInFails_blamesTheServer_notTheUsersWiFi() async {
        let vm = viewModel(auth: ScriptedAuth([nil]), online: true, defaults: freshDefaults())
        await vm.authenticate()
        XCTAssertEqual(vm.failure, .server)
    }

    func test_withoutANetworkMonitor_aFailureStillReadsAsNetwork() async {
        let vm = viewModel(auth: ScriptedAuth([nil]), online: nil, defaults: freshDefaults())
        await vm.authenticate()
        XCTAssertEqual(vm.failure, .network)
    }

    // MARK: - Saved conversations instead of a blocking error

    func test_expiredSession_signInFails_opensTheSavedConversations() async {
        let defaults = freshDefaults()
        defaults.set("host-user", forKey: ChatAuthInitViewModel.lastLoginIdentifierKey)
        let vm = viewModel(auth: ScriptedAuth([nil, nil, nil]), session: ScriptedSession(stored: .sample, expired: true),
                           defaults: defaults, retryDelays: [60])
        await vm.checkAuthenticationStatus()
        XCTAssertEqual(vm.authState, .authenticated(.sample))
        XCTAssertTrue(vm.isOfflineSession)
        XCTAssertNil(vm.failure)
    }

    /// An account switch without sign-out: the saved chats belong to someone else.
    func test_savedSessionOfAnotherHostUser_isNeverOpenedOffline() async {
        let defaults = freshDefaults()
        defaults.set("previous-user", forKey: ChatAuthInitViewModel.lastLoginIdentifierKey)
        let vm = viewModel(auth: ScriptedAuth([nil]), session: ScriptedSession(stored: .sample, expired: true),
                           defaults: defaults)
        await vm.checkAuthenticationStatus()
        XCTAssertEqual(vm.authState, .failed)
        XCTAssertFalse(vm.isOfflineSession)
    }

    /// Installed before the sign-in record existed: nothing proves whose chats these are.
    func test_noSignInRecord_isNeverOpenedOffline() async {
        let vm = viewModel(auth: ScriptedAuth([nil]), session: ScriptedSession(stored: .sample, expired: true),
                           defaults: freshDefaults())
        await vm.checkAuthenticationStatus()
        XCTAssertEqual(vm.authState, .failed)
    }

    func test_noSavedSession_signInFails_showsTheFailureScreen() async {
        let defaults = freshDefaults()
        defaults.set("host-user", forKey: ChatAuthInitViewModel.lastLoginIdentifierKey)
        let vm = viewModel(auth: ScriptedAuth([nil]), defaults: defaults)
        await vm.checkAuthenticationStatus()
        XCTAssertEqual(vm.authState, .failed)
    }

    /// Offline, chat keeps signing in again; once it works it says so to the rest of chat.
    func test_offlineSession_signsInAgainInTheBackground_andAnnouncesIt() async throws {
        let defaults = freshDefaults()
        defaults.set("host-user", forKey: ChatAuthInitViewModel.lastLoginIdentifierKey)
        let bus = RecordingBus()
        let vm = viewModel(auth: ScriptedAuth([nil, nil, .sample]), session: ScriptedSession(stored: .sample, expired: true),
                           defaults: defaults, bus: bus)
        await vm.checkAuthenticationStatus()
        XCTAssertTrue(vm.isOfflineSession)

        for _ in 0..<100 where vm.isOfflineSession { try await Task.sleep(nanoseconds: 20_000_000) }

        XCTAssertFalse(vm.isOfflineSession)
        XCTAssertEqual(bus.loginCount, 1)
    }

    func test_successfulSignIn_recordsTheHostUser() async {
        let defaults = freshDefaults()
        let vm = viewModel(auth: ScriptedAuth([.sample]), defaults: defaults)
        await vm.authenticate()
        XCTAssertEqual(defaults.string(forKey: ChatAuthInitViewModel.lastLoginIdentifierKey), "host-user")
    }

    // MARK: - Chat list title

    func test_title_followsTheConnection() {
        typealias S = ChatConnectionStatus.State
        XCTAssertEqual(ChatConnectionStatus.state(live: true, online: true, notConnectedFor: 0, grace: 3), S.connected)
        XCTAssertEqual(ChatConnectionStatus.state(live: false, online: false, notConnectedFor: 0, grace: 3), S.waitingForNetwork)
        XCTAssertEqual(ChatConnectionStatus.state(live: false, online: true, notConnectedFor: 1, grace: 3), S.connected,
                       "A normal start does not flash Connecting…")
        XCTAssertEqual(ChatConnectionStatus.state(live: false, online: true, notConnectedFor: 3, grace: 3), S.connecting)
    }

    func test_liveRealtime_keepsTheListTitle() async {
        let status = ChatConnectionStatus(realtime: RecordingRealtimeClient(), network: FixedNetwork(online: true))
        await status.refresh()
        XCTAssertEqual(status.state, .connected)
    }
}

// MARK: - Doubles

final class ScriptedAuth: AuthUseCasesProtocol, AuthenticateUseCaseProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var results: [AuthSessionInfo?]
    init(_ results: [AuthSessionInfo?]) { self.results = results }
    var authenticate: AuthenticateUseCaseProtocol { self }
    func execute() async -> AuthSessionInfo? {
        lock.withLock { results.isEmpty ? nil : results.removeFirst() }
    }
}

final class ScriptedSession: CurrentSessionUseCaseProtocol, @unchecked Sendable {
    let stored: CurrentSession?
    let expired: Bool
    init(stored: CurrentSession? = nil, expired: Bool = false) { self.stored = stored; self.expired = expired }
    func saveAuthenticatedSession(_ authInfo: AuthSessionInfo) async throws -> CurrentSession { .sample }
    func loadCurrentSession() async throws -> CurrentSession? { stored }
    func clearSession() async throws {}
    func shouldReauthenticate() async throws -> Bool { expired }
}

struct FixedNetwork: NetworkMonitoringProtocol {
    let online: Bool
    func currentSnapshot() async -> NetworkSnapshot {
        NetworkSnapshot(timestamp: Date(), status: online ? .wifi : .disconnected,
                        isExpensive: false, isConstrained: false, isReachable: online)
    }
}

final class RecordingBus: EventBusProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var logins = 0
    var loginCount: Int { lock.withLock { logins } }
    func publish<E: DomainEvent>(_ event: E) async {
        if event is UserChatDidLoginEvent { lock.withLock { logins += 1 } }
    }
    func stream<E: DomainEvent>(for type: E.Type) -> AsyncStream<E> { AsyncStream { _ in } }
    func on<E: MatchableDomainEvent>(_ target: E) -> AsyncStream<Void> { AsyncStream { _ in } }
}

extension CurrentSession {
    static let sample = CurrentSession(
        redirectUrl: "", sessionId: "s", appId: "a", userId: "u", email: "", name: "",
        tenantId: "", organisationId: "", country: "", phone: "", expiresAt: nil)
}

extension AuthSessionInfo {
    static let sample = AuthSessionInfo(
        redirectUrl: "", sessionId: "s", appId: "a", userId: "u", email: "", name: "",
        tenantId: "", organisationId: "", country: "", phone: "", expiresAt: Date(timeIntervalSinceNow: 3600))
}
