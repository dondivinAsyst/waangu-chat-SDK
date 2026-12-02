//
//  AdminMessageTextView.swift
//  WhatsAppClone
//
//  Created by Muharrem Efe Çayırbahçe on 19.01.2025.
//

import SwiftUI
import WaanguSharedUI

struct AdminMessageTextView: View {
    var channel: ChannelItem
    
    var body: some View {
        VStack {
            if channel.isCreatedByMe {
                textView("You created this group. Tap to add\n members.")
                    
            } else {
                textView("\(channel.creatorName) created this group.")
                textView("\(channel.creatorName) added you.")
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    private func textView(_ text: String) -> some View {
        Text(text)
            .multilineTextAlignment(.center)
            .font(.footnote)
            .padding(8)
            .padding(.horizontal, 5)
//            .background(.bubbleWhite)
            .clipShape(RoundedRectangle(cornerRadius: AppCornerRadius.sm, style: .continuous))
            .shadow(color: Color(.systemGray3).opacity(0.1), radius: 5, x: 0, y: 20)
    }
}


