//
//  BusinessSkeletons.swift
//  FeatureChat
//
//  Loading placeholders for the business screens, built from the shared `SkeletonView`
//  (WaanguSharedUI) and shaped like the content they stand in for: the screen header, the
//  22 pt rows card, the product grid and the product page. They replace page-load spinners only;
//  action spinners inside buttons stay.
//

import SwiftUI
import WaanguSharedUI

/// The layout a loading screen shows until its data arrives.
enum BusinessSkeletonKind {
    /// Header, then one rows card.
    case list(rows: Int = 5)
    /// Header, a tall summary card, then a short rows card.
    case detail
    /// Header, then a two-column product grid.
    case grid(items: Int = 6)
    /// A 330 pt photo, then the name, price and description lines.
    case product
}

/// A full-page placeholder: opaque page background, top aligned, so it can sit in `.overlay`.
struct BusinessSkeletonPage: View {
    var kind: BusinessSkeletonKind = .list()
    var showsHeader = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch kind {
                case .list(let rows):
                    header
                    BusinessSkeletonRows(count: rows)
                case .detail:
                    header
                    BusinessSkeletonCard(height: 170)
                    BusinessSkeletonRows(count: 3)
                case .grid(let items):
                    header
                    BusinessSkeletonGrid(count: items)
                case .product:
                    SkeletonView(height: 330, cornerRadius: 0)
                    VStack(alignment: .leading, spacing: 10) {
                        SkeletonView(width: 220, height: 26)
                        SkeletonView(width: 120, height: 22)
                        SkeletonView(height: 14)
                        SkeletonView(width: 240, height: 14)
                    }
                    .padding(.horizontal, 20)
                    BusinessSkeletonCard(height: 68)
                    BusinessSkeletonCard(height: 52)
                }
            }
            .padding(.bottom, 24)
        }
        .scrollDisabled(true)
        .ignoresSafeArea(edges: kind.isProduct ? .top : [])
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .businessPage()
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(BusinessStrings.loading)
        .transition(.opacity)
    }

    @ViewBuilder
    private var header: some View {
        if showsHeader {
            VStack(alignment: .leading, spacing: 8) {
                SkeletonView(width: 90, height: 13)
                SkeletonView(width: 200, height: 30, cornerRadius: AppCornerRadius.sm)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
    }
}

private extension BusinessSkeletonKind {
    var isProduct: Bool { if case .product = self { return true } else { return false } }
}

/// A rows card placeholder: an icon circle and two lines per row, 1 pt dividers between.
struct BusinessSkeletonRows: View {
    var count = 5

    var body: some View {
        BusinessRowsCard {
            ForEach(0..<count, id: \.self) { index in
                if index > 0 { BusinessDivider(leading: 64) }
                BusinessSkeletonRow()
            }
        }
    }
}

/// One row: 36 pt circle, title and sub line, 56 pt tall at least.
struct BusinessSkeletonRow: View {
    var body: some View {
        HStack(spacing: 12) {
            SkeletonView(width: 36, height: 36, cornerRadius: 18)
            VStack(alignment: .leading, spacing: 6) {
                SkeletonView(width: 150, height: 14)
                SkeletonView(width: 100, height: 11)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
    }
}

/// A single 22 pt-radius card of a given height.
struct BusinessSkeletonCard: View {
    var height: CGFloat

    var body: some View {
        SkeletonView(height: height, cornerRadius: 22)
            .padding(.horizontal, 16)
    }
}

/// Two-column product tiles: a square photo, a name line and a price line.
struct BusinessSkeletonGrid: View {
    var count = 6

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
            ForEach(0..<count, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 8) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            GeometryReader { proxy in
                                SkeletonView(width: proxy.size.width, height: proxy.size.height, cornerRadius: 18)
                            }
                        }
                    SkeletonView(width: 110, height: 13)
                    SkeletonView(width: 70, height: 13)
                }
            }
        }
        .padding(.horizontal, 16)
    }
}
