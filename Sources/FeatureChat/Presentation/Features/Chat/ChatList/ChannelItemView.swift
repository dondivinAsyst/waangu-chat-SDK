//
//  ChannelItemView.swift
//  WhatsAppClone
//
//  Created by Muharrem Efe Çayırbahçe on 7.01.2025.
//

import SwiftUI
import WaanguSharedUI

struct ChannelItemView: View {
    let channel: ChannelItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            CircularProfileImageView(channel, size: .medium)
            
            VStack(alignment: .leading, spacing: 3) {
                titleTextView()
                lastMessagePreviewTextView()
            }
        }
    }
    
    private func titleTextView() -> some View {
        HStack {
            Text(channel.title)
                .lineLimit(3)
//                .bold()
            
            Spacer()
            
            Text(channel.lastMessageTimestamp.dayOrTimeRepresentation)
                .foregroundStyle(.gray)
                .font(.appSubheadline)
        }
    }
    
    private func lastMessagePreviewTextView() -> some View {
        HStack(spacing: 4) {
            if channel.lastMessageType != .text {
                Image(systemName: channel.lastMessageType.iconName)
                    .foregroundStyle(.gray)
                    .imageScale(.small)
            }
            
            Text(channel.previewMessage)
                .font(.appCallout)
                .lineLimit(2)
                .foregroundStyle(.gray)
        }
    }
}

