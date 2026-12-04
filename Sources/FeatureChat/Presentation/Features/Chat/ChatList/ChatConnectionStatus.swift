//
//  ChatConnectionStatus.swift
//  FeatureChat
//
//  What the chat list title says about the connection, as WhatsApp and Telegram do: the title
//  becomes "Connecting…" or "Waiting for network" while chat is not live, and the saved
//  conversations stay readable underneath.
//

import Foundation
import WaanguCoreKit

@MainActor
final class ChatConnectionStatus: ObservableObject {

    enum State: Equatable {
        /// Live: the title stays the list's own.
        case connected
        /// Online, but chat's realtime link is not up yet.
        case connecting
        /// The device has no network.
        case waitingForNetwork
    }

    @Published private(set) var state: State = .connected

    private let realtime: any RealtimeClientProtocol
    private let network: any NetworkMonitoringProtocol
    private let pollInterval: TimeInterval
    /// A link that comes up within this time after chat opens, or after a short drop, never
    /// shows "Connecting…": the title does not flicker on every normal start.
    private let grace: TimeInterval
    private var notConnectedSince: Date?

    init(realtime: any RealtimeClientProtocol,
         network: any NetworkMonitoringProtocol,
         pollInterval: TimeInterval = 2,
         grace: TimeInterval = 3) {
        self.realtime = realtime
        self.network = network
        self.pollInterval = pollInterval
        self.grace = grace
    }

    /// Reads the state again and again while the calling view is on screen.
    ///
    /// Polled, not observed: `observeConnectionState()` hands every caller the same stream, and
    /// a second reader would take states away from the reconnect sequence that listens there.
    func watch() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(nanoseconds: UInt64(pollInterval * 1_000_000_000))
        }
    }

    func refresh(now: Date = Date()) async {
        let live = await realtime.connectionState.isConnected
        let online = await network.isConnected
        if live {
            notConnectedSince = nil
        } else if notConnectedSince == nil {
            notConnectedSince = now
        }
        let waited = notConnectedSince.map { now.timeIntervalSince($0) } ?? 0
        let next = Self.state(live: live, online: online, notConnectedFor: waited, grace: grace)
        if next != state { state = next }
    }

    nonisolated static func state(live: Bool, online: Bool,
                                  notConnectedFor: TimeInterval, grace: TimeInterval) -> State {
        if live { return .connected }
        if !online { return .waitingForNetwork }
        return notConnectedFor >= grace ? .connecting : .connected
    }
}
