//
//  BusinessCardStyle.swift
//  FeatureChat
//
//  The two surfaces the Business screens share: a titled white card on the grouped background,
//  and the bar fixed at the bottom of a screen that holds its main action.
//

import SwiftUI
import WaanguSharedUI

/// A white rounded card with an optional small title above it and a note below it.
struct BusinessCard<Content: View>: View {
    var title: String?
    var footer: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
            }
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 16)
            if let footer {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
            }
        }
    }
}

extension View {
    /// The fixed bar at the bottom of a Business screen.
    func businessBottomBar() -> some View {
        padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.regularMaterial)
            .overlay(alignment: .top) { ChatColors.separator.frame(height: 0.5) }
    }
}

/// The full-width pill that carries a screen's main action.
struct BusinessPrimaryButton: View {
    let title: String
    let icon: String
    var isWorking = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isWorking {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Capsule().fill(ChatColors.primary))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
