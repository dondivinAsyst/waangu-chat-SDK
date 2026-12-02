//
//  ChatThemeTests.swift
//  FeatureChatTests
//
//  The host's theme tokens replace the chat's colours one by one; a token left nil keeps
//  the chat's own colour, so a host that passes nothing sees the chat as before.
//

import XCTest
import SwiftUI
import WaanguSharedUI
@testable import WaanguFeatureChat

final class ChatThemeTests: XCTestCase {

    override func tearDown() {
        ChatThemeStore.shared.theme = ChatTheme()
        super.tearDown()
    }

    func test_noTheme_keepsEveryCurrentColour() {
        ChatThemeStore.shared.theme = ChatTheme()

        XCTAssertEqual(ChatColors.primary, AppColors.primary)
        XCTAssertEqual(ChatColors.primaryText, AppColors.textPrimary)
        XCTAssertEqual(ChatColors.secondaryText, AppColors.subtitleGray)
        XCTAssertEqual(ChatColors.cardBackground, AppColors.cardBackground)
        XCTAssertEqual(ChatColors.separator, AppColors.separator)
        XCTAssertEqual(ChatBubbleStyle.background(for: .sent), Color("bubbleSent", bundle: .module))
        XCTAssertEqual(ChatBubbleStyle.background(for: .received), Color("bubbleReceived", bundle: .module))
        XCTAssertEqual(ChatBubbleStyle.foreground(for: .light), Color(.label))
        XCTAssertEqual(ChatBubbleStyle.foreground(for: .dark), .white)
        // The accent follows the brand primary in both schemes (no second blue).
        XCTAssertEqual(ChatBubbleStyle.accent(for: .light), AppColors.primary)
        XCTAssertEqual(ChatBubbleStyle.accent(for: .dark), AppColors.primary)
    }

    func test_everyToken_replacesItsColour() {
        ChatThemeStore.shared.theme = ChatTheme(
            primary: .red, bubbleSent: .orange, bubbleReceived: .yellow, bubbleText: .purple,
            primaryText: .cyan, secondaryText: .brown, cardBackground: .mint, separator: .pink)

        XCTAssertEqual(ChatColors.primary, .red)
        XCTAssertEqual(ChatColors.primaryText, .cyan)
        XCTAssertEqual(ChatColors.secondaryText, .brown)
        XCTAssertEqual(ChatColors.cardBackground, .mint)
        XCTAssertEqual(ChatColors.separator, .pink)
        XCTAssertEqual(ChatBubbleStyle.background(for: .sent), .orange)
        XCTAssertEqual(ChatBubbleStyle.background(for: .received), .yellow)
        XCTAssertEqual(ChatBubbleStyle.foreground(for: .dark), .purple)
        XCTAssertEqual(ChatBubbleStyle.accent(for: .light), .red, "The brand accent inside bubbles follows primary")
    }

    /// A host that sets only one token keeps the chat's colour for all the others.
    func test_onlyPrimary_leavesTheRestUnchanged() {
        ChatThemeStore.shared.theme = ChatTheme(primary: .red)

        XCTAssertEqual(ChatColors.primary, .red)
        XCTAssertEqual(ChatColors.secondaryText, AppColors.subtitleGray)
        XCTAssertEqual(ChatColors.cardBackground, AppColors.cardBackground)
        XCTAssertEqual(ChatBubbleStyle.background(for: .sent), Color("bubbleSent", bundle: .module))
    }

    func test_defaultTheme_hasNoToken() {
        let theme = ChatTheme()
        XCTAssertNil(theme.primary)
        XCTAssertNil(theme.bubbleSent)
        XCTAssertNil(theme.bubbleReceived)
        XCTAssertNil(theme.bubbleText)
        XCTAssertNil(theme.primaryText)
        XCTAssertNil(theme.secondaryText)
        XCTAssertNil(theme.cardBackground)
        XCTAssertNil(theme.separator)
    }
}
