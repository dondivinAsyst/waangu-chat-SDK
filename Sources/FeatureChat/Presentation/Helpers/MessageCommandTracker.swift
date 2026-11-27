//
//  MessageCommandTracker.swift
//  FeatureChat
//
//  Waits for Core's answer to a message command — pin, star, report, forward,
//  vote — so the screen learns of a refusal (backend, 24 Nov 2026):
//
//  - the answer is an `ACK` on `waangu-chat/{userId}`, `SUCCESS` or `ERROR`,
//    carrying the request's `codeMessage` (posted as `.messageCommandSettled`);
//  - Core sends no `ACK` at all when it cannot tell who sent the command, so a
//    command that gets no answer in time is reported as unconfirmed.
//

import Foundation
import Combine

@MainActor
final class MessageCommandTracker {

    /// How a tracked command ended.
    enum Result: Equatable {
        case accepted
        case refused(reason: String?)
        case timedOut
    }

    private struct Pending {
        let operations: Set<String>?
        let onResult: (Result) -> Void
        let timeout: Task<Void, Never>
    }

    private var pending: [String: Pending] = [:]
    private var observation: AnyCancellable?
    private let timeoutNanoseconds: UInt64

    init(timeoutSeconds: Double = 20, center: NotificationCenter = .default) {
        timeoutNanoseconds = UInt64(timeoutSeconds * 1_000_000_000)
        observation = center.publisher(for: .messageCommandSettled)
            .compactMap { $0.object as? MessageCommandOutcome }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] outcome in self?.settle(outcome) }
    }

    /// Waits for the answer about `codeMessage`. A newer command on the same
    /// message replaces the older wait: only the latest change is on screen.
    ///
    /// - Parameter refusedAs: the operation names a refusal of this command
    ///   carries (`PIN`…); a success is matched by `codeMessage` alone, its
    ///   `operation` being the event type. `nil` accepts any refusal.
    func track(codeMessage: String,
               refusedAs operations: Set<String>? = nil,
               onResult: @escaping (Result) -> Void) {
        guard !codeMessage.isEmpty else { return }
        pending[codeMessage]?.timeout.cancel()
        let wait = timeoutNanoseconds
        let timeout = Task { [weak self] in
            try? await Task.sleep(nanoseconds: wait)
            guard !Task.isCancelled else { return }
            self?.finish(codeMessage, with: .timedOut)
        }
        pending[codeMessage] = Pending(operations: operations, onResult: onResult, timeout: timeout)
    }

    func settle(_ outcome: MessageCommandOutcome) {
        guard let waiting = pending[outcome.codeMessage] else { return }
        if outcome.refused {
            if let operations = waiting.operations, !operations.contains(outcome.operation) { return }
            finish(outcome.codeMessage, with: .refused(reason: outcome.reason))
        } else {
            finish(outcome.codeMessage, with: .accepted)
        }
    }

    private func finish(_ codeMessage: String, with result: Result) {
        guard let waiting = pending.removeValue(forKey: codeMessage) else { return }
        waiting.timeout.cancel()
        waiting.onResult(result)
    }
}
