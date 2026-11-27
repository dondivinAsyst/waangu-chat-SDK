//
//  BusinessSettingsCard.swift
//  FeatureChat
//
//  Settings → the person's businesses as a layered card: two pale cards under it say "there is a
//  collection here", the stacked logos say whose, and a waiting invitation hangs under it.
//  A person who only has an invitation sees the invitation strip alone.
//

import SwiftUI
import WaanguSharedUI

struct BusinessSettingsCard: View {

    let entries: BusinessSettingsEntries
    let onOpenBusinesses: () -> Void
    let onOpenInvitations: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if entries.manage {
                businessesButton
            }
            if entries.hasInvitations {
                invitationStrip
            }
        }
        .background(ChatColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: ChatColors.primary.opacity(0.08), radius: 12, y: 8)
        .padding(.bottom, entries.manage ? 16 : 0)
        .background(alignment: .bottom) {
            if entries.manage { ghostCards }
        }
        .animation(.businessEase(0.4), value: entries)
    }

    private var businessesButton: some View {
        Button(action: onOpenBusinesses) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(BusinessStrings.businessSection)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(BusinessStrings.myBusinessesTitle)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(ChatColors.primaryText)
                        if entries.businessCount > 0 {
                            Text(BusinessStrings.spacesCount(entries.businessCount, more: entries.hasMoreBusinesses))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .contentTransition(.numericText())
                        }
                    }
                    Spacer()
                    stackedLogos
                }
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private var invitationStrip: some View {
        Button(action: onOpenInvitations) {
            HStack(spacing: 10) {
                Image(systemName: "envelope")
                Text(BusinessStrings.invitationsPending(entries.invitationCount))
                    .font(.subheadline.weight(.medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
            }
            .foregroundStyle(ChatColors.primary)
            .padding(.horizontal, 16)
            .frame(height: 48)
            .background(ChatColors.primary.opacity(0.12))
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    /// Up to three logos, each overlapping the one before it.
    private var stackedLogos: some View {
        HStack(spacing: -10) {
            ForEach(Array(entries.businessLogoURLs.enumerated()), id: \.offset) { _, url in
                logo(url)
            }
        }
        .accessibilityHidden(true)
    }

    private func logo(_ urlString: String?) -> some View {
        let placeholder = Image(systemName: "storefront")
            .font(.footnote)
            .foregroundStyle(ChatColors.primary)
            .frame(width: 36, height: 36)
            .background(ChatColors.primary.opacity(0.12))
        return Group {
            if let url = urlString.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 36, height: 36)
        .background(ChatColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(ChatColors.cardBackground, lineWidth: 2.5)
        )
    }

    /// The two pale cards peeking out under the main one.
    private var ghostCards: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(ChatColors.cardBackground.opacity(0.35))
                .frame(height: 40)
                .padding(.horizontal, 24)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(ChatColors.cardBackground.opacity(0.65))
                .frame(height: 40)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
        .accessibilityHidden(true)
    }
}
