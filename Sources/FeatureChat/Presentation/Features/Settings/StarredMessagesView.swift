// FeatureChat/Presentation/Features/Settings/StarredMessagesView.swift
//
// MESSENGER-05.7 — Settings › Starred messages: what this account starred,
// latest first; a tap opens the conversation.

import SwiftUI
import WaanguSharedUI

struct StarredMessagesView: View {
    @StateObject private var viewModel: StarredMessagesViewModel
    let title: String
    let t: (String) -> String
    let onOpen: (ConversationType) -> Void

    init(viewModel: @autoclosure @escaping () -> StarredMessagesViewModel,
         title: String,
         t: @escaping (String) -> String,
         onOpen: @escaping (ConversationType) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.title = title
        self.t = t
        self.onOpen = onOpen
    }

    var body: some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView(message, systemImage: "exclamationmark.triangle")
        case .loaded(let rows) where rows.isEmpty:
            ContentUnavailableView(
                t(ChatTranslationKeys.STARRED_EMPTY),
                systemImage: "star",
                description: Text(t(ChatTranslationKeys.STARRED_EMPTY_HINT))
            )
        case .loaded(let rows):
            List(rows) { row in
                Button { onOpen(row.conversation) } label: { rowView(row) }
                    .buttonStyle(.plain)
            }
            .listStyle(.plain)
        }
    }

    private func rowView(_ row: StarredMessageRow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(row.senderName)
                    .font(.subheadline.weight(.semibold))
                if !row.conversationTitle.isEmpty, row.conversationTitle != row.senderName {
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                    Text(row.conversationTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(row.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.caption2)
                    .foregroundStyle(ChatColors.primary)
                    .padding(.top, 3)
                Text(row.preview)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(3)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
