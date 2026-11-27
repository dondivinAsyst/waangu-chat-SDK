//
//  BusinessOrderEventModifier.swift
//  FeatureChat
//
//  Lets an order screen read its order again when a commerce event for it arrives.
//

import Combine
import SwiftUI

/// The order a tapped commerce line in the thread opens.
struct CommerceOrderTarget: Identifiable, Equatable {
    let orderRequestId: String
    var id: String { orderRequestId }
}

extension View {

    /// Runs `perform` when a commerce event names `requestId`. The event is a signal only: `perform`
    /// reads the order again, and the state shown comes from that read (contract §5).
    func onBusinessOrderEvent(requestId: String, perform: @escaping () -> Void) -> some View {
        onReceive(
            NotificationCenter.default.publisher(for: BusinessOrderEvents.name)
                .receive(on: DispatchQueue.main)
        ) { notification in
            guard let id = notification.userInfo?[BusinessOrderEvents.requestIdKey] as? String,
                  id.caseInsensitiveCompare(requestId) == .orderedSame else { return }
            perform()
        }
    }
}
