import SwiftUI
import WaanguCoreKit

/// Channels could not be read: says so in place, with a way to try again. Shared by
/// the channel list and a channel's room.
struct ChannelLoadErrorRow: View {
    let message: String
    let translationService: (any TranslationServiceProtocol)?
    let onRetry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.icloud")
                .font(.system(size: 20))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            Button(translationService.commonText("retry"), action: onRetry)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ChatColors.primary)
                .buttonStyle(.borderless)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .transition(.opacity)
    }
}
