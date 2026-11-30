// MARK: - SharedUI/Tokens/AppPrimaryColorEnvironment.swift

import SwiftUI

/// The primary colour SharedUI components draw with: buttons, toggles, selection, focus rings.
///
/// It defaults to ``AppColors/primary``, so a screen that sets nothing looks exactly as before.
/// A module that lets its host recolour it (the chat, through `ChatTheme`) sets it once at its
/// root with ``SwiftUI/View/appPrimaryColor(_:)``, and every SharedUI component below follows.
private struct AppPrimaryColorKey: EnvironmentKey {
    static let defaultValue: Color = AppColors.primary
}

public extension EnvironmentValues {
    var appPrimaryColor: Color {
        get { self[AppPrimaryColorKey.self] }
        set { self[AppPrimaryColorKey.self] = newValue }
    }
}

public extension View {
    /// Recolours every SharedUI component inside this view with `color` in place of
    /// ``AppColors/primary``.
    func appPrimaryColor(_ color: Color) -> some View {
        environment(\.appPrimaryColor, color)
    }
}
