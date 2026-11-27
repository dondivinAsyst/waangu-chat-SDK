//
//  ChatTheme.swift
//  FeatureChat
//
//  Couleurs que l'application hôte peut imposer au Chat.
//

import SwiftUI
import WaanguSharedUI

/// Colours a host app can give the chat, passed in `ChatDependencies(theme:)`.
///
/// Every token is optional: one left `nil` keeps the chat's own colour, so a host that
/// passes nothing — or only `primary` — sees the chat exactly as before for the rest.
/// For light and dark mode, pass a dynamic colour (for example
/// `Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })`).
public struct ChatTheme: @unchecked Sendable {
    /// Brand colour: buttons, links, selection, badges, and the accent inside bubbles.
    public var primary: Color?
    /// Background of the user's own message bubbles.
    public var bubbleSent: Color?
    /// Background of received message bubbles.
    public var bubbleReceived: Color?
    /// Main text colour inside bubbles.
    public var bubbleText: Color?
    /// Main text outside bubbles: titles, names, list rows, screen text.
    public var primaryText: Color?
    /// Secondary text: subtitles, timestamps, previews.
    public var secondaryText: Color?
    /// Background of cards and grouped surfaces.
    public var cardBackground: Color?
    /// Dividers and separators.
    public var separator: Color?

    public init(
        primary: Color? = nil,
        bubbleSent: Color? = nil,
        bubbleReceived: Color? = nil,
        bubbleText: Color? = nil,
        primaryText: Color? = nil,
        secondaryText: Color? = nil,
        cardBackground: Color? = nil,
        separator: Color? = nil
    ) {
        self.primary = primary
        self.bubbleSent = bubbleSent
        self.bubbleReceived = bubbleReceived
        self.bubbleText = bubbleText
        self.primaryText = primaryText
        self.secondaryText = secondaryText
        self.cardBackground = cardBackground
        self.separator = separator
    }
}

// MARK: - Current theme

/// The theme the running chat was given. Set once by `ChatFeature` from its dependencies;
/// read by `ChatColors` and `ChatBubbleStyle` from SwiftUI and UIKit code alike, which is
/// why it is a locked holder and not only an environment value.
final class ChatThemeStore: @unchecked Sendable {
    static let shared = ChatThemeStore()
    private let lock = NSLock()
    private var current = ChatTheme()

    var theme: ChatTheme {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }
}

/// The chat's colours: the host's token when it gave one, the chat's own otherwise.
enum ChatColors {
    private static var theme: ChatTheme { ChatThemeStore.shared.theme }

    static var primary: Color { theme.primary ?? AppColors.primary }
    static var primaryText: Color { theme.primaryText ?? AppColors.textPrimary }
    static var secondaryText: Color { theme.secondaryText ?? AppColors.subtitleGray }
    static var cardBackground: Color { theme.cardBackground ?? AppColors.cardBackground }
    static var separator: Color { theme.separator ?? AppColors.separator }
}
