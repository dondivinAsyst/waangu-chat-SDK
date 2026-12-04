//
//  ChatAuthInitViewModel.swift
//  FeatureChat
//
//  Created by Don divin on 5/20/26.
//

import Foundation
import Combine
import WaanguCoreKit

@MainActor
public final class ChatAuthInitViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published public var authState: AuthState = .initializing
    /// Pourquoi le démarrage a échoué — l'écran en tire son icône et son texte.
    /// C'était une phrase déjà rédigée, en français quelle que soit la langue.
    @Published public private(set) var failure: ChatStartFailure?
    /// Nouvel essai en cours depuis l'écran d'échec : on reste sur cet écran,
    /// le bouton tourne, au lieu de repasser par « Initialisation ».
    @Published public private(set) var isRetrying = false
    /// Chat opened with the conversations saved on this device because signing in again
    /// failed; a new sign-in runs in the background until it succeeds.
    @Published public private(set) var isOfflineSession = false
    
    // MARK: - Dependencies
    private let authUseCases: AuthUseCasesProtocol
    private let currentSessionUseCase: CurrentSessionUseCaseProtocol
    private let eventBus: any EventBusProtocol
    private let discussionRepository: DiscussionRepositoryProtocol
    /// Tells "offline" from "the server failed". Without one, a failure reads as offline.
    private let networkMonitor: (any NetworkMonitoringProtocol)?
    /// The host's user, sent as `user_identifier` at sign-in. Saved conversations open
    /// offline only when the last successful sign-in was for this same user.
    private let loginIdentifier: String?
    private let defaults: UserDefaults
    private let backgroundRetryDelays: [TimeInterval]
    private var renewalTask: Task<Void, Never>?

    /// The host user the last successful chat sign-in was made for.
    static let lastLoginIdentifierKey = "chatLastLoginIdentifier"

    // MARK: - Init
    public init(
        authUseCases: AuthUseCasesProtocol,
        currentSessionUseCase: CurrentSessionUseCaseProtocol,
        eventBus: any EventBusProtocol,
        discussionRepository: DiscussionRepositoryProtocol,
        networkMonitor: (any NetworkMonitoringProtocol)? = nil,
        loginIdentifier: String? = nil,
        defaults: UserDefaults = .standard,
        backgroundRetryDelays: [TimeInterval] = [5, 10, 20, 30, 60]
    ) {
        self.authUseCases = authUseCases
        self.currentSessionUseCase = currentSessionUseCase
        self.eventBus = eventBus
        self.discussionRepository = discussionRepository
        self.networkMonitor = networkMonitor
        self.loginIdentifier = loginIdentifier
        self.defaults = defaults
        self.backgroundRetryDelays = backgroundRetryDelays.isEmpty ? [5] : backgroundRetryDelays
    }
    
    // MARK: - Public Methods
    
    /// Check authentication status on app launch
    public func checkAuthenticationStatus() async {
        debugLog("session to check authentication session: started")
        authState = .initializing
        failure = nil
//      await authenticate()
        do {
            if let session = try await currentSessionUseCase.loadCurrentSession() {
                if try await currentSessionUseCase.shouldReauthenticate() {
//                    await authenticate()
                    await authenticate(offlineFallback: session)
                } else {
                    
                    authState = .authenticated(session)
                    performFullSync()
                    await eventBus.publish(UserChatDidLoginEvent(userId: session.userId))
                }
             
            } else {
               
                await authenticate()
            }
        } catch {
            debugLog("❌ Failed to check authentication status: \(error)")
            await authenticate()
        }
    }
    
    public func authenticate() async {
        await authenticate(offlineFallback: nil)
    }

    /// - Parameter offlineFallback: the saved session. When signing in again fails for a
    ///   network or server reason and it belongs to the same host user, chat opens with the
    ///   saved conversations instead of the failure screen.
    func authenticate(offlineFallback: CurrentSession?) async {
        authState = .initializing
        failure = nil
        
        // Add a small delay for better UX (shows animation)
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        await attemptAuthentication(offlineFallback: offlineFallback)
    }
    
    public func retry() async {
        guard !isRetrying else { return }
        isRetrying = true
        defer { isRetrying = false }
        await attemptAuthentication()
    }
    
    // MARK: - Private Methods
    
    private func attemptAuthentication(offlineFallback: CurrentSession? = nil) async {
        switch await signIn() {
        case .success(let session):
            failure = nil
            authState = .authenticated(session)
        case .failure(let reason):
            if reason != .session, let offlineFallback, canOpenOffline() {
                openOffline(offlineFallback)
            } else {
                fail(reason)
            }
        }
    }

    /// Signs in to chat and saves the session. Announces the sign-in on success.
    private func signIn() async -> Result<CurrentSession, ChatStartFailure> {
        // Aucune réponse du service d'authentification : hors ligne, ou le serveur.
        guard let authInfo = await authUseCases.authenticate.execute() else {
            return .failure(await unreachableReason())
        }
        // Réponse reçue, mais la session n'a pas pu être enregistrée.
        guard let session = await persistAuthenticatedSession(authInfo: authInfo) else {
            return .failure(.session)
        }
        if let loginIdentifier, !loginIdentifier.isEmpty {
            defaults.set(loginIdentifier, forKey: Self.lastLoginIdentifierKey)
        }
        await eventBus.publish(UserChatDidLoginEvent(userId: authInfo.userId))
        return .success(session)
    }

    /// The device is online, so the server failed — unless nothing can tell.
    private func unreachableReason() async -> ChatStartFailure {
        guard let networkMonitor else { return .network }
        return await networkMonitor.isConnected ? .server : .network
    }

    /// Saved conversations may be shown only to the host user they were synced for.
    private func canOpenOffline() -> Bool {
        guard let loginIdentifier, !loginIdentifier.isEmpty else { return false }
        return defaults.string(forKey: Self.lastLoginIdentifierKey) == loginIdentifier
    }

    private func openOffline(_ session: CurrentSession) {
        failure = nil
        isOfflineSession = true
        authState = .authenticated(session)
        startBackgroundRenewal()
    }

    /// Signs in again with growing pauses until it works or the user signs out. Holds this view
    /// model while it runs: the start screen is gone once chat is open.
    private func startBackgroundRenewal() {
        guard renewalTask == nil else { return }
        let bus = eventBus
        renewalTask = Task { [self] in
            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    for await _ in bus.subscribe(to: UserDidLogoutEvent.self) { return }
                }
                group.addTask { await self.renewUntilSignedIn() }
                await group.next()
                group.cancelAll()
            }
            renewalTask = nil
        }
    }

    private func renewUntilSignedIn() async {
        var attempt = 0
        while !Task.isCancelled {
            let delay = backgroundRetryDelays[min(attempt, backgroundRetryDelays.count - 1)]
            attempt += 1
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if Task.isCancelled { return }
            if case .success = await signIn() {
                isOfflineSession = false
                return
            }
        }
    }
    
    private func fail(_ reason: ChatStartFailure) {
        failure = reason
        authState = .failed
    }
    
    private func persistAuthenticatedSession(authInfo: AuthSessionInfo) async -> CurrentSession? {
        var retryCount = 0
        let maxRetries = 3
        
        while retryCount < maxRetries {
            do {
                let session = try await currentSessionUseCase.saveAuthenticatedSession(authInfo)
                
                debugLog("✅ Session persisted successfully")
                return session
            } catch {
                let errorDescription = "\(error)"
                
                if errorDescription.contains("no such table") && retryCount < maxRetries - 1 {
                    retryCount += 1
                    debugLog("⚠️ Database not ready yet (attempt \(retryCount)/\(maxRetries)), retrying in 500ms...")
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    continue
                } else {
                    debugLog("❌ Failed to persist authenticated session: \(error)")
                    return nil
                }
            }
        }
        
        debugLog("❌ Failed to persist authenticated session after \(maxRetries) attempts")
        return nil
    }
    
    /// The full sync in flight, if any. `checkAuthenticationStatus()` can run
    /// more than once at start-up; without this, each call stacks another full
    /// sync on top of the previous one.
    private var fullSyncTask: Task<Void, Never>?
    
    private func performFullSync() {
        guard fullSyncTask == nil else {
            debugLog("🌎⏭️ Full sync already running, skipping")
            return
        }
        fullSyncTask = Task {
            defer { fullSyncTask = nil }
            do {
                debugLog("🌎🔄 Starting full conversation and message sync...")
                try await discussionRepository.performFullSync(limit: 50)
                debugLog("🌎✅ Full sync completed successfully")
                // After the sync, not before: the server rows have to be here
                // before the local ones can be folded into them.
                await discussionRepository.deduplicateConversationsIfNeeded()
            } catch {
                debugLog("🌎❌ Full sync failed: \(error)")
                // ✅ Record sync failure
                SyncHealthMonitor.shared.recordSyncFailure(topic: .conversations, error: error)
                // Don't block authentication on sync failure
            }
        }
    }
}

// MARK: - Start Failure
public enum ChatStartFailure: Error, Equatable, Sendable {
    /// Le service d'authentification n'a pas répondu.
    case network
    /// Il a répondu, mais la session locale n'a pas pu être créée.
    case session
    /// L'appareil est en ligne, mais le service n'a pas répondu correctement.
    case server
}

// MARK: - Auth State
public enum AuthState: Equatable {
    case initializing
    case authenticated(CurrentSession)
    case failed
    
    public static func == (lhs: AuthState, rhs: AuthState) -> Bool {
        switch (lhs, rhs) {
        case (.initializing, .initializing):
            return true
        case (.authenticated, .authenticated):
            return true
        case (.failed, .failed):
            return true
        default:
            return false
        }
    }
}
