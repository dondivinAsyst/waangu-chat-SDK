//
//  RealtimeReconnectionTests.swift
//  WaanguChatSDKTests
//
//  The MQTT connect-then-drop loop: a broker that accepts the connection and then closes it
//  must not be retried at the first, shortest delay forever, and a host's own CocoaMQTT 3.1.1
//  client must not make our MQTT 5 replies unreadable.
//

import XCTest
@testable import WaanguRealtimeTransportKit

final class RealtimeReconnectionTests: XCTestCase {

    private func manager(resetAfter: TimeInterval = 30) -> ReconnectionManager {
        ReconnectionManager(policy: ReconnectionPolicy(
            maxAttempts: 0, baseDelay: 1, maxDelay: 60, jitterRange: 0...0,
            resetAfterConnectedFor: resetAfter))
    }

    func test_whileReconnecting_theAttemptCountGoesUp() async {
        let m = manager()
        let first = await m.nextAttempt(continuing: nil)
        let second = await m.nextAttempt(continuing: first)
        XCTAssertEqual(first, 1)
        XCTAssertEqual(second, 2)
    }

    /// The loop seen in the field: connect, drop at once, again and again. Each round must back off.
    func test_aConnectionThatDropsAtOnce_continuesTheCount_andTheDelayGrows() async {
        let m = manager()
        var delays: [TimeInterval] = []
        for _ in 0..<4 {
            let attempt = await m.nextAttempt(continuing: nil)   // just connected: no attempt in progress
            delays.append(await m.nextDelay(attempt: attempt) ?? -1)
            await m.reset()                                      // the reconnect "succeeds"…
        }                                                        // …and drops again immediately
        XCTAssertEqual(delays, [1, 2, 4, 8])
    }

    /// A connection that held long enough is a real recovery: the next drop starts again at 1.
    func test_aConnectionThatHeld_startsAgainAtTheFirstAttempt() async {
        let m = manager(resetAfter: 0)
        _ = await m.nextAttempt(continuing: nil)
        await m.reset()
        _ = await m.nextAttempt(continuing: nil)
        await m.reset()

        let attempt = await m.nextAttempt(continuing: nil)
        XCTAssertEqual(attempt, 1)
    }

    /// A CocoaMQTT 3.1.1 client elsewhere in the app flips the shared parser setting to "3.1.1";
    /// the transport puts it back before connecting and subscribing.
    func test_mqtt5ParsingIsRestored_afterAnotherClientChangedIt() {
        let key = "cocoamqtt.emqx.version"
        let previous = UserDefaults.standard.string(forKey: key)
        defer { UserDefaults.standard.set(previous, forKey: key) }
        UserDefaults.standard.set("3.1.1", forKey: key)

        MQTTTransport.restoreMQTT5Parsing()

        XCTAssertEqual(UserDefaults.standard.string(forKey: key), "5.0")
    }
}
