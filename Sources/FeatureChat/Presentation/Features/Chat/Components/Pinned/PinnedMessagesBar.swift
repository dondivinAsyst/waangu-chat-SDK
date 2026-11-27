//
//  PinnedMessagesBar.swift
//  FeatureChat
//
//  MESSENGER-05.7 — the pinned messages of a conversation, under the header.
//  Same behaviour as WhatsApp's pinned bar: one line, the latest pin first;
//  a tap opens that message in the thread and the next tap shows the next pin.
//

import SwiftUI
import WaanguSharedUI

struct PinnedMessagesBar: View {
    /// Latest first, never empty when the bar is shown.
    let pinned: [MessageDataItem]
    let t: (String) -> String
    let onOpen: (MessageDataItem) -> Void

    /// Which pin the bar shows. UI-only: it never leaves this view.
    @State private var position = 0

    private var current: MessageDataItem? {
        guard !pinned.isEmpty else { return nil }
        return pinned[position % pinned.count]
    }

    var body: some View {
        if let current {
            Button {
                onOpen(current)
                position = (position + 1) % max(pinned.count, 1)
            } label: {
                HStack(spacing: 10) {
                    if pinned.count > 1 {
                        positionTrack
                    }
                    Image(systemName: "pin.fill")
                        .font(.footnote)
                        .foregroundStyle(ChatColors.primary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ChatColors.primary)
                        Text(preview(of: current))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.bar)
            }
            .buttonStyle(.plain)
            .onChange(of: pinned.count) { _, _ in position = 0 }
        }
    }

    private var title: String {
        pinned.count > 1
            ? t(ChatTranslationKeys.PINNED_MESSAGES_COUNT).replacingOccurrences(of: "%1$s", with: "\(pinned.count)")
            : t(ChatTranslationKeys.PINNED_MESSAGE)
    }

    /// One segment per pin, the shown one in the primary colour.
    private var positionTrack: some View {
        VStack(spacing: 2) {
            ForEach(pinned.indices, id: \.self) { index in
                Capsule()
                    .fill(index == position % pinned.count ? ChatColors.primary : ChatColors.primary.opacity(0.25))
                    .frame(width: 2.5)
            }
        }
        .frame(height: 30)
    }

    private func preview(of message: MessageDataItem) -> String {
        MessagePreviewLabel.text(for: message, t: t)
    }
}
