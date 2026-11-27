//
//  BusinessScreenHeader.swift
//  FeatureChat
//
//  The title block every Business screen opens with: a small grey label over a 30 pt title.
//  The navigation bar keeps its round back button and the swipe back; only its own title is
//  hidden (`businessNavigationBar()`), so the title is not shown twice.
//

import SwiftUI
import WaanguSharedUI

struct BusinessScreenHeader: View {
    var eyebrow: String? = BusinessStrings.businessSection
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let eyebrow {
                Text(eyebrow)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ChatColors.secondaryText)
            }
            Text(title)
                .font(.system(size: 30, weight: .semibold))
                .tracking(-0.6)
                .foregroundStyle(ChatColors.primaryText)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }
}

extension View {
    /// The navigation bar of a Business screen: transparent, no title of its own, round buttons.
    func businessNavigationBar() -> some View {
        navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}
