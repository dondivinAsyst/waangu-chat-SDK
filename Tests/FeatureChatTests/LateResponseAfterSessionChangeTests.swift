//
//  LateResponseAfterSessionChangeTests.swift
//  FeatureChatTests
//
//  CHAT-FE-SDK-W360-B13, F-04 — une réponse serveur arrivée après une
//  déconnexion ou un changement de compte ne doit rien écrire : la purge de
//  déconnexion est ponctuelle, elle ne rattrape pas une écriture tardive.
//

import XCTest
import WaanguCoreKit
import WaanguStorageKit
@testable import WaanguFeatureChat

final class LateResponseAfterSessionChangeTests: XCTestCase {

    // MARK: - Flux temps réel

    /// Un événement livré après le départ du compte propriétaire n'est pas appliqué,
    /// ni aucun des suivants : le flux est abandonné.
    func test_realtimeStream_dropsEventsOnceTheOwnerIsGone() async {
        let session = SessionBox("me")
        let applied = Applied()
        let stream = AsyncStream<ChatSyncEventDTO> { continuation in
            for id in ["e1", "e2", "e3"] {
                continuation.yield(ChatSyncEventDTO(type: "message", referenceId: id, conversationId: "c",
                                                    payload: nil, at: 0))
            }
            continuation.finish()
        }

        await ChatFeature.apply(stream, ownedBy: "me", currentUserId: { session.value }) { event in
            await applied.add(event.referenceId ?? "")
            if event.referenceId == "e1" { session.set("") } // logout lands after the first event
        }

        let ids = await applied.ids
        XCTAssertEqual(ids, ["e1"], "Nothing may be applied once the owning account has left")
    }

    func test_realtimeStream_appliesEverything_whileTheOwnerStays() async {
        let applied = Applied()
        let stream = AsyncStream<ChatSyncEventDTO> { continuation in
            for id in ["e1", "e2"] {
                continuation.yield(ChatSyncEventDTO(type: "message", referenceId: id, conversationId: "c",
                                                    payload: nil, at: 0))
            }
            continuation.finish()
        }

        await ChatFeature.apply(stream, ownedBy: "me", currentUserId: { "me" }) { event in
            await applied.add(event.referenceId ?? "")
        }

        let ids = await applied.ids
        XCTAssertEqual(ids, ["e1", "e2"])
    }
}

private actor Applied {
    private(set) var ids: [String] = []
    func add(_ id: String) { ids.append(id) }
}

private final class SessionBox: @unchecked Sendable {
    private let lock = NSLock()
    private var current: String
    init(_ initial: String) { current = initial }
    var value: String { lock.lock(); defer { lock.unlock() }; return current }
    func set(_ new: String) { lock.lock(); current = new; lock.unlock() }
}
