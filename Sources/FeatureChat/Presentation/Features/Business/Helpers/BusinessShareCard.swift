//
//  BusinessShareCard.swift
//  FeatureChat
//
//  The card a business share shows inside the chat's own text bubble, drawn like the link preview
//  card that bubble already holds. The bubble itself (shape, colors, tail, time, ticks, reply,
//  forwarded label, context menu) stays the chat room's.
//

import SwiftUI
import WaanguSharedUI

/// The share a tapped card opens. The card id is the message's own `codeMessage`.
struct CommerceShareTarget: Identifiable, Equatable {
    let codeMessage: String
    let receivedAt: Date
    var id: String { codeMessage }
}

struct BusinessShareCard: View {

    /// `STOREFRONT` (whole catalog) or `PRODUCT`, as the message carries it.
    let commerceShare: String
    let onOpen: () -> Void

    /// Wide enough for the label and its icon; the text bubble takes it into its width.
    static let minimumWidth: CGFloat = 210

    private var isCatalog: Bool { commerceShare.uppercased() == "STOREFRONT" }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 10) {
                Image(systemName: "storefront")
                    .font(.title3)
                    .foregroundStyle(ChatColors.primary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isCatalog ? BusinessStrings.sharedCatalogLabel : BusinessStrings.sharedProductLabel)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(BusinessStrings.seeCard)
                        .font(.caption)
                        .foregroundStyle(ChatColors.primary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The link preview card's own background and corner.
            .background(Color(.systemGray6).opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}
