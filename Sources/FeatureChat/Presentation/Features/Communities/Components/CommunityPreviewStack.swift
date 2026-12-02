//
//  CommunityPreviewStack.swift
//  FeatureChat
//
//  The shape of a community, before there is one.
//

import SwiftUI
import WaanguSharedUI

/// The signature element of the Communities empty state and of the
/// create-community intro (reference-grade-mobile-ui §1.6, §4 "Empty state").
///
/// A ghost of what the tab will hold: a community card — its rounded-square
/// avatar and name — over its rooms, announcements first, then groups, the
/// order the server returns them in. Two cards peek behind it: a person can
/// belong to several communities (§4 "Stacked preview").
///
/// Placeholder bars only, never invented names or counts (§7), so it needs no
/// translation and never pretends to be the user's data.
@available(iOS 16.0, *)
struct CommunityPreviewStack: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fanned = false

    var body: some View {
        frontCard
            // The two cards behind take the front card's exact size, then
            // slide out from under it: 8 pt per layer, inset 12 pt, fading.
            .background(alignment: .bottom) {
                cardShape
                    .opacity(0.6)
                    .padding(.horizontal, 12)
                    .offset(y: fanned ? 8 : 0)
            }
            .background(alignment: .bottom) {
                cardShape
                    .opacity(0.3)
                    .padding(.horizontal, 24)
                    .offset(y: fanned ? 16 : 0)
            }
            .padding(.bottom, 16)
            .onAppear {
                guard !fanned else { return }
                if reduceMotion {
                    fanned = true
                } else {
                    withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.6).delay(0.15)) {
                        fanned = true
                    }
                }
            }
            .accessibilityHidden(true)
    }

    // MARK: - Pieces

    private var frontCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                // The community's mark: the outline glyph in the brand blue,
                // bare — no tinted tile behind it, no fill inside it (§0.9, §7).
                ChatSymbolBadge(symbol: "person.3", size: 44)
                VStack(alignment: .leading, spacing: 6) {
                    bar(width: 120, height: 10)
                    bar(width: 72, height: 8)
                }
                Spacer(minLength: 0)
            }
            .padding(16)

            Divider().padding(.leading, 16)
            room(symbol: "megaphone", width: 96)
            Divider().padding(.leading, 56)
            room(symbol: "person.2", width: 132)
            Divider().padding(.leading, 56)
            room(symbol: "person.2", width: 84)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardShape)
        .shadow(color: Color.black.opacity(0.04), radius: 2, y: 1)
    }

    /// One room of the community: its icon, bare in the brand blue (§0.9), a
    /// name and a last line.
    private func room(symbol: String, width: CGFloat) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(ChatColors.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 6) {
                bar(width: width, height: 9)
                bar(width: 56, height: 7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func bar(width: CGFloat, height: CGFloat) -> some View {
        Capsule()
            .fill(Color(UIColor.tertiarySystemFill))
            .frame(width: width, height: height)
    }

    private var cardShape: some View {
        RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous)
            .fill(Color(UIColor.secondarySystemGroupedBackground))
            .overlay(
                RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous)
                    .strokeBorder(Color(UIColor.separator).opacity(0.4), lineWidth: 0.5)
            )
    }
}
