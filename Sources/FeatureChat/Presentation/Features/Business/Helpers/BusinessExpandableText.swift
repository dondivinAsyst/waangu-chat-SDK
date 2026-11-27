//
//  BusinessExpandableText.swift
//  FeatureChat
//
//  A long text (a business description) cut to a few lines, with « Afficher plus » /
//  « Afficher moins » under it. The link appears only when the text is really cut; the height
//  animates so what follows slides down, and the last visible line fades out when collapsed.
//

import SwiftUI
import WaanguSharedUI

struct BusinessExpandableText: View {
    let text: String
    var lineLimit = 4
    var font: Font = .system(size: 15)
    var color: Color = ChatColors.primaryText.opacity(0.8)
    var lineSpacing: CGFloat = 0

    @State private var isExpanded = false
    @State private var fullHeight: CGFloat = 0
    @State private var limitedHeight: CGFloat = 0

    /// The full text is taller than the cut one, so there is something to reveal.
    private var isTruncated: Bool { fullHeight > limitedHeight + 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // The full text is always laid out; only the visible height changes, so the content
            // below slides instead of jumping (animating `lineLimit` swaps two layouts).
            Text(text)
                .font(font)
                .foregroundStyle(color)
                .lineSpacing(lineSpacing)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .frame(height: visibleHeight, alignment: .top)
                .clipped()
                .mask(fadeMask)
                .background(measure(limited: true))
                .background(measure(limited: false))
            if isTruncated {
                Button {
                    withAnimation(.businessEase(0.42)) { isExpanded.toggle() }
                } label: {
                    Text(isExpanded ? BusinessStrings.showLess : BusinessStrings.showMore)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ChatColors.primary)
                        .contentTransition(.opacity)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Cut height until both heights are known, so a long text never flashes at full size.
    private var visibleHeight: CGFloat? {
        guard limitedHeight > 0 else { return nil }
        guard isTruncated else { return nil }
        return isExpanded ? fullHeight : limitedHeight
    }

    /// Collapsed, the last line fades out instead of ending abruptly.
    private var fadeMask: some View {
        VStack(spacing: 0) {
            Color.black
            LinearGradient(colors: [.black, isExpanded || !isTruncated ? .black : .clear],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 22)
        }
    }

    /// An invisible copy of the text, cut or full, whose height is read to know whether the
    /// visible text is cut.
    private func measure(limited: Bool) -> some View {
        Text(text)
            .font(font)
            .lineSpacing(lineSpacing)
            .lineLimit(limited ? lineLimit : nil)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .background(GeometryReader { proxy in
                Color.clear
                    .onAppear { store(proxy.size.height, limited: limited) }
                    .onChange(of: proxy.size.height) { _, height in store(height, limited: limited) }
            })
            .accessibilityHidden(true)
    }

    private func store(_ height: CGFloat, limited: Bool) {
        if limited { limitedHeight = height } else { fullHeight = height }
    }
}
