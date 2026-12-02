import SwiftUI
import WaanguSharedUI

enum ChatBubbleStyle {
    static func background(for direction: MessageDirection) -> Color {
        let theme = ChatThemeStore.shared.theme
        return direction == .sent
            ? theme.bubbleSent ?? Color("bubbleSent", bundle: .module)
            : theme.bubbleReceived ?? Color("bubbleReceived", bundle: .module)
    }

    static func foreground(for colorScheme: ColorScheme) -> Color {
        ChatThemeStore.shared.theme.bubbleText ?? (colorScheme == .dark ? .white : Color(.label))
    }

    static func secondaryForeground(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.72) : Color(.secondaryLabel)
    }

    static func mutedOverlay(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.04)
    }

    /// The brand accent for interactive marks inside a bubble — a chosen poll
    /// option, its result bar, a call to action.
    ///
    /// These are the exact values of the `AppPrimary` colorset, written as hex
    /// rather than read from the asset catalog: `Color("AppPrimary")` resolves to
    /// nothing from inside this package, and a colour that fails to resolve does
    /// not fall back or warn — it draws clear, so the mark simply vanishes.
    /// A host `ChatTheme.primary` replaces both values.
    ///
    /// Now read from `ChatColors.primary`: the same host override, falling back to
    /// the code token `AppColors.primary`, which is light/dark aware and never draws
    /// clear. A bubble's accent is therefore the same brand blue as the rest of chat.
    static func accent(for colorScheme: ColorScheme) -> Color {
        ChatColors.primary
    }
}
