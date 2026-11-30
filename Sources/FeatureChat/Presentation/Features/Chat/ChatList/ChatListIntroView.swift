//
//  ChatListIntroView.swift
//  FeatureChat
//
//  Ce que voit la boîte de réception tant qu'aucune discussion n'existe.
//

import SwiftUI
import WaanguSharedUI

/// The inbox before the first conversation: a sketch of the list that will appear, one line
/// saying what to do, and one button that opens the contact sheet.
///
/// Same place as WhatsApp's, Telegram's and Signal's empty chat list: a picture, one line, one
/// "start a chat" action. Primary colour only, from `ChatColors` (the host's theme, or ours).
/// The view knows nothing of the coordinator: it gets its text and calls `onStartChat`.
struct ChatListIntroView: View {
    let title: String
    let message: String
    let actionTitle: String
    let onStartChat: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        VStack(spacing: 0) {
            ghostList
                .arrive(shown: shown, index: 0, reduceMotion: reduceMotion)

            VStack(spacing: 8) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(ChatColors.primaryText)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(ChatColors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 28)
            .accessibilityElement(children: .combine)
            .arrive(shown: shown, index: 1, reduceMotion: reduceMotion)

            CustomButton(
                title: actionTitle,
                icon: "square.and.pencil",
                isFullWidth: false,
                action: onStartChat
            )
            .padding(.top, 24)
            .arrive(shown: shown, index: 2, reduceMotion: reduceMotion)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: 360)
        .onAppear { shown = true }
    }

    // MARK: Picture

    /// Three conversation rows still to come: the first one sharp, with an unread badge,
    /// the next two fading away.
    private var ghostList: some View {
        VStack(spacing: 0) {
            ForEach(Self.rows.indices, id: \.self) { index in
                ghostRow(Self.rows[index], highlighted: index == 0)
                    .opacity(Self.rows[index].opacity)
                if index < Self.rows.count - 1 {
                    Rectangle()
                        .fill(ChatColors.separator.opacity(0.5))
                        .frame(height: 0.5)
                        .padding(.leading, 68)
                }
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: 280)
        .background(
            RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous)
                .fill(ChatColors.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous)
                .stroke(ChatColors.separator.opacity(0.6), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.06), radius: 16, x: 0, y: 8)
        .accessibilityHidden(true)
    }

    private func ghostRow(_ row: GhostRow, highlighted: Bool) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(highlighted ? ChatColors.primary.opacity(0.16) : ChatColors.secondaryText.opacity(0.16))
                .frame(width: 44, height: 44)
                .overlay {
                    if highlighted {
                        Image(systemName: "person.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(ChatColors.primary)
                    }
                }

            VStack(alignment: .leading, spacing: 8) {
                Capsule()
                    .fill(ChatColors.primaryText.opacity(highlighted ? 0.22 : 0.14))
                    .frame(width: row.nameWidth, height: 9)
                Capsule()
                    .fill(ChatColors.secondaryText.opacity(0.16))
                    .frame(width: row.previewWidth, height: 7)
            }

            Spacer(minLength: 8)

            if highlighted {
                Text("1")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Circle().fill(ChatColors.primary))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private struct GhostRow {
        let nameWidth: CGFloat
        let previewWidth: CGFloat
        let opacity: Double
    }

    private static let rows: [GhostRow] = [
        GhostRow(nameWidth: 96, previewWidth: 140, opacity: 1),
        GhostRow(nameWidth: 72, previewWidth: 120, opacity: 0.6),
        GhostRow(nameWidth: 84, previewWidth: 104, opacity: 0.3)
    ]
}

// MARK: - Entrance

private extension View {
    /// Rises 14 pt and fades in, one part after another. Nothing moves under reduce motion.
    func arrive(shown: Bool, index: Int, reduceMotion: Bool) -> some View {
        let visible = shown || reduceMotion
        return self
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 14)
            .animation(
                reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.6).delay(Double(index) * 0.08),
                value: shown
            )
    }
}
