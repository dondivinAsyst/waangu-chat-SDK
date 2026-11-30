//
//  ChatsTabCoordinator.swift
//  FeatureChat
//
//  Chats tab coordinator following FeatureWallet pattern
//

import SwiftUI
import WaanguNavigationKit

@MainActor
@Observable
public final class ChatsTabCoordinator: TabStackCoordinator {

    /// The stack of another tab that this coordinator's screens are pushed on.
    ///
    /// A chat opened from a Settings screen (Business « Écrire », a team inbox) belongs on that
    /// screen's stack, as on WhatsApp: Back returns to the storefront, not to the chat list. The
    /// chat screens are typed to this coordinator, so a hosted instance drives the host's path.
    struct Host {
        let path: @MainActor () -> NavigationPath
        let setPath: @MainActor (NavigationPath) -> Void
    }

    public var navigationPath: NavigationPath {
        get { host?.path() ?? ownPath }
        set {
            if let host { host.setPath(newValue) } else { ownPath = newValue }
        }
    }
    private var ownPath = NavigationPath()
    private let host: Host?
    /// Depth of the host's stack where the chat screens start: their « back to the list » stops there.
    private var hostBaseDepth = 0

    public var onCrossFeature: ((NavigationIntent) -> Void)?
    public var onExitToMainApp: (() -> Void)?
    public var pendingAction: (() -> Void)?

    /// Shows a community that belongs to the Communities tab — one the user just created from
    /// the new-chat sheet. `ChatCoordinator` switches tab and pushes it there, the same way
    /// `CommunitiesTabCoordinator.onOpenConversation` works the other way round. Unset when
    /// the communities module is off, and then nothing happens.
    public var onOpenCommunity: ((String) -> Void)?

    public func openCommunity(_ communityId: String) {
        guard !communityId.isEmpty else { return }
        onOpenCommunity?(communityId)
    }
    
    public let feature: ChatFeature

    /// Live chat room view models keyed by conversation id.
    /// Profile and group info screens reuse the same instance as the active chat room.
    private var chatRoomViewModelCache: [String: ChatRoomViewModel] = [:]
    
    public init(feature: ChatFeature) {
        self.feature = feature
        self.host = nil
        ChatAppearanceStore.shared.delegate = self
    }

    /// A coordinator whose screens go on another tab's stack. It is not the appearance store's
    /// delegate: that stays the chats tab's.
    init(feature: ChatFeature, hostedBy host: Host) {
        self.feature = feature
        self.host = host
    }

    /// Opens a chat screen on the host's stack, above the screen that asked for it.
    func open(_ route: ChatsTabRoute) {
        hostBaseDepth = navigationPath.count
        push(route)
    }

    /// Back to the chat list: the root of the chats tab, or, on a host's stack, the screen the chat
    /// was opened from.
    public func popToRoot() {
        let extra = navigationPath.count - (host == nil ? 0 : hostBaseDepth)
        guard extra > 0 else { return }
        navigationPath.removeLast(extra)
    }

    func chatRoomViewModel(
        for conversationId: String,
        make: () -> ChatRoomViewModel
    ) -> ChatRoomViewModel {
        if let cached = chatRoomViewModelCache[conversationId] {
            cached.syncChatAppearanceFromStore()
            return cached
        }
        let viewModel = make()
        chatRoomViewModelCache[conversationId] = viewModel
        return viewModel
    }

    func removeChatRoomViewModel(for conversationId: String) {
        chatRoomViewModelCache.removeValue(forKey: conversationId)
    }

    /// Drops every cached chat room view model. Call when tearing down the chat
    /// stack (header back → popToRoot) so stale receiver/messages can't leak
    /// into the next opened conversation.
    func clearChatRoomViewModelCache() {
        chatRoomViewModelCache.removeAll()
    }

    func syncCachedChatAppearances() {
        for viewModel in chatRoomViewModelCache.values {
            viewModel.syncChatAppearanceFromStore()
        }
    }
    
    public func view() -> some View {
        ChatsTabView(coordinator: self)
    }
    
    public func start() { }
    
    public func handle(_ route: ChatsTabRoute) {
        switch route {
        case .root: popToRoot()
        default: push(route)
        }
    }
}

extension ChatsTabCoordinator: ChatAppearanceStoreDelegate {
    func chatAppearanceDidChange() {
        syncCachedChatAppearances()
    }
}
