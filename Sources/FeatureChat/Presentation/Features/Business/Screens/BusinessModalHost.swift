//
//  BusinessModalHost.swift
//  FeatureChat
//
//  Shows a Business screen from outside Settings (a sheet in a conversation), with its own
//  navigation stack. The screens and their routes are the same ones Settings uses.
//

import SwiftUI

struct BusinessModalHost: View {

    let feature: ChatFeature
    let root: BusinessRoute
    /// Opens a conversation from a sheet: the host dismisses the sheet first.
    var onOpenConversation: ((ConversationType) -> Void)?

    @State private var path: [BusinessRoute] = []
    @Environment(\.dismiss) private var dismiss

    private var open: ((ConversationType) -> Void)? {
        guard let onOpenConversation else { return nil }
        return { type in dismiss(); onOpenConversation(type) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            BusinessDestinationView(route: root, feature: feature, onNavigate: { path.append($0) }, onBack: { dismiss() },
                                    onOpenConversation: open)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(BusinessStrings.close) { dismiss() } }
                }
                .navigationDestination(for: BusinessRoute.self) { route in
                    BusinessDestinationView(
                        route: route, feature: feature, onNavigate: { path.append($0) },
                        onBack: { if !path.isEmpty { path.removeLast() } },
                        onOpenConversation: open)
                }
        }
    }
}
