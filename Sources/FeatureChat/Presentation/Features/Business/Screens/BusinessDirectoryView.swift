//
//  BusinessDirectoryView.swift
//  FeatureChat
//
//  Settings → Annuaire des entreprises: search by text and category.
//  Layout and motion follow the design (v4 · B1 Annuaire).
//

import SwiftUI
import WaanguSharedUI

struct BusinessDirectoryView: View {

    @StateObject private var viewModel: BusinessDirectoryViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let onOpen: (BusinessSummary) -> Void

    init(viewModel: BusinessDirectoryViewModel, onOpen: @escaping (BusinessSummary) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpen = onOpen
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(title: BusinessStrings.directoryTitle)
                    .businessRise(0)
                searchField
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    .businessRise(1)
                if !viewModel.categories.isEmpty {
                    categoryChips
                        .padding(.bottom, 16)
                        .businessRise(1)
                }
                results
                    .padding(.horizontal, 16)
                    .businessRise(2)
            }
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .overlay {
            if viewModel.isLoading && viewModel.results.isEmpty {
                BusinessSkeletonPage(kind: .list())
            } else if let message = viewModel.errorMessage, viewModel.results.isEmpty {
                VStack(spacing: 12) {
                    Text(message).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button(BusinessStrings.retry) { Task { await viewModel.search() } }
                }
                .padding()
            }
        }
        .businessNavigationBar()
        .onChange(of: viewModel.category) { _, _ in Task { await viewModel.search() } }
        .task { await viewModel.start() }
        .refreshable { await viewModel.search() }
        .tint(ChatColors.primary)
    }

    // MARK: Search

    /// White capsule, 44 pt, inside the page. The search runs on the keyboard's Search key, and
    /// again when the field is emptied.
    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
            TextField(BusinessStrings.searchPrompt, text: $viewModel.query)
                .font(.system(size: 16))
                .foregroundStyle(ChatColors.primaryText)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit { Task { await viewModel.search() } }
                .onChange(of: viewModel.query) { _, value in
                    if value.isEmpty { Task { await viewModel.search() } }
                }
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(ChatColors.cardBackground, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
    }

    // MARK: Categories

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(BusinessStrings.allCategories, code: "")
                ForEach(viewModel.categories) { chip($0.name, code: $0.code) }
            }
            .padding(.horizontal, 16)
        }
    }

    /// 36 pt, 15/500. On: primary with white text. Off: white with a hairline ring.
    private func chip(_ label: String, code: String) -> some View {
        let isOn = viewModel.category == code
        return Button { viewModel.category = code } label: {
            Text(label)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isOn ? Color.white : ChatColors.primaryText)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(Capsule().fill(isOn ? ChatColors.primary : ChatColors.cardBackground))
                .overlay(Capsule().strokeBorder(Color.black.opacity(isOn ? 0 : 0.08), lineWidth: 0.5))
                .animation(.easeInOut(duration: 0.32), value: isOn)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Results

    private var results: some View {
        LazyVStack(spacing: 12) {
            ForEach(viewModel.results) { business in
                Button { onOpen(business) } label: {
                    DirectoryCard(business: business, categoryName: viewModel.categoryName)
                }
                .buttonStyle(ScaleButtonStyle())
                .transition(cardTransition)
                .task { await viewModel.loadMoreIfNeeded(current: business) }
            }
            if viewModel.isEmpty {
                emptyCard.transition(.opacity)
            }
        }
        .animation(.businessEase(0.5), value: viewModel.results.map(\.id))
        .animation(.businessEase(0.45), value: viewModel.isEmpty)
    }

    /// A card that arrives rises in (0.4 s); one filtered out folds away to 0.96.
    private var cardTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(y: 14)),
            removal: .opacity.combined(with: .scale(scale: 0.96))
        )
    }

    private var emptyCard: some View {
        VStack(spacing: 4) {
            Text(BusinessStrings.directoryEmpty)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ChatColors.primaryText)
            Text(BusinessStrings.directoryEmptyHint)
                .font(.system(size: 14))
                .foregroundStyle(ChatColors.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// White card, radius 22: a 96 pt cover, the 52 pt logo overlapping it by 30 pt, then the name
/// (17/600), the verified seal and the category (14, grey), a chevron on the right.
private struct DirectoryCard: View {
    let business: BusinessSummary
    let categoryName: (String) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // No cover in the directory entry: the design's placeholder tint holds its place.
            ChatColors.primary.opacity(0.14)
                .frame(height: 96)
            HStack(alignment: .top, spacing: 12) {
                logo.padding(.top, -30)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Text(business.displayName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(ChatColors.primaryText)
                            .lineLimit(1)
                        // Shown only when Identity returned `verified: true`.
                        if business.isVerified {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(ChatColors.primary)
                                .accessibilityLabel(BusinessStrings.verified)
                        }
                    }
                    if let meta {
                        Text(meta)
                            .font(.system(size: 14))
                            .foregroundStyle(ChatColors.secondaryText)
                            .lineLimit(1)
                    }
                }
                .padding(.top, 8)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 14)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .background(ChatColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    /// The category, or the description when the business has none.
    private var meta: String? {
        if let category = business.category, !category.isEmpty { return categoryName(category) }
        if let description = business.description, !description.isEmpty { return description }
        return nil
    }

    private var logo: some View {
        let placeholder = Image(systemName: "storefront")
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(ChatColors.primary)
            .frame(width: 52, height: 52)
            .background(ChatColors.cardBackground)
        return Group {
            if let url = business.logoURL.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(ChatColors.cardBackground, lineWidth: 3)
        )
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        .accessibilityHidden(true)
    }
}
