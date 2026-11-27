//
//  RepliesView.swift
//  FeatureChat
//
//  « Réponses et étiquettes » (design v5 · S2): a segmented control between the quick replies
//  (title, /shortcut, text) and the tags; « Nouvelle réponse » / « Nouvelle étiquette » at the
//  bottom. A reply opens in a sheet with the server's preview of its variables.
//

import SwiftUI
import WaanguSharedUI

struct RepliesView: View {

    @StateObject private var viewModel: RepliesViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab: Tab = .replies
    @State private var editedReply: EditedReply?
    @State private var editedTag: EditedTag?

    private enum Tab: Hashable { case replies, tags }
    struct EditedReply: Identifiable { var reply: QuickReply; let isNew: Bool; var id: String { reply.id } }
    struct EditedTag: Identifiable { var tag: ConversationTag; let isNew: Bool; var id: String { tag.id } }

    init(viewModel: RepliesViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName,
                                     title: viewModel.canEdit ? BusinessStrings.repliesAndTags : BusinessStrings.quickReplies)
                    .padding(.bottom, -4)
                    .businessRise(0)
                if viewModel.canEdit {
                    BusinessSegmented(options: [(Tab.replies, BusinessStrings.quickReplies), (Tab.tags, BusinessStrings.tagsTab)],
                                      selection: $tab)
                        .businessRise(1)
                }
                Group {
                    switch tab {
                    case .replies: repliesList
                    case .tags: tagsList
                    }
                }
                .id(tab)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 12)))
                .businessRise(2)
            }
            .padding(.bottom, 110)
            .animation(.businessEase(0.38), value: tab)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if viewModel.canEdit {
                BusinessPrimaryButton(title: tab == .replies ? BusinessStrings.newReply : BusinessStrings.newTag, icon: "plus") {
                    let id = UUID().uuidString.lowercased()
                    if tab == .replies {
                        editedReply = EditedReply(reply: QuickReply(id: id, title: "", content: ""), isNew: true)
                    } else {
                        editedTag = EditedTag(tag: ConversationTag(id: id, name: ""), isNew: true)
                    }
                }
                .shadow(color: ChatColors.primary.opacity(0.28), radius: 8, y: 6)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
        .overlay { if viewModel.isLoading && viewModel.replies.isEmpty { BusinessSkeletonPage(kind: .list()) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(item: $editedReply) { edited in
            ReplyEditor(viewModel: viewModel, reply: edited.reply, isNew: edited.isNew) { editedReply = nil }
                .businessSheetStyle([.large])
        }
        .sheet(item: $editedTag) { edited in
            TagEditor(viewModel: viewModel, tag: edited.tag, isNew: edited.isNew) { editedTag = nil }
                .businessSheetStyle([.medium])
        }
        .businessToast($viewModel.notice)
        .tint(ChatColors.primary)
    }

    private var repliesList: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.repliesCount(viewModel.replies.count))
            BusinessRowsCard {
                if viewModel.replies.isEmpty && !viewModel.isLoading { BusinessEmptyText(text: BusinessStrings.noReplies) }
                ForEach(Array(viewModel.replies.enumerated()), id: \.element.id) { index, reply in
                    if index > 0 { BusinessDivider() }
                    Button { editedReply = EditedReply(reply: reply, isNew: false) } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 8) {
                                    Text(reply.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(ChatColors.primaryText)
                                    if let shortcut = reply.shortcut {
                                        Text(shortcut)
                                            .font(.system(size: 13, weight: .medium).monospaced())
                                            .foregroundStyle(ChatColors.primary)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1)
                                            .background(Capsule().fill(ChatColors.primary.opacity(0.1)))
                                    }
                                }
                                Text(reply.content).font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText).lineLimit(2)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tertiary)
                        }
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .animation(.businessEase(0.45), value: viewModel.replies.map(\.id))
            BusinessNote(text: BusinessStrings.repliesNote)
        }
    }

    private var tagsList: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.tagsCount(viewModel.tags.count))
            BusinessRowsCard {
                if viewModel.tags.isEmpty && !viewModel.isLoading { BusinessEmptyText(text: BusinessStrings.noTags) }
                ForEach(Array(viewModel.tags.enumerated()), id: \.element.id) { index, tag in
                    if index > 0 { BusinessDivider() }
                    Button { editedTag = EditedTag(tag: tag, isNew: false) } label: {
                        HStack(spacing: 12) {
                            Circle().fill(ChatColors.primary).frame(width: 12, height: 12)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(tag.name).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                                if let description = tag.description, !description.isEmpty {
                                    Text(description).font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .animation(.businessEase(0.45), value: viewModel.tags.map(\.id))
            BusinessNote(text: BusinessStrings.tagsNote)
        }
    }
}

/// Title, /shortcut, text; the variables found in the text with a value each, « Aperçu » (the
/// server fills them and lists what is missing), then delete / save.
private struct ReplyEditor: View {
    @ObservedObject var viewModel: RepliesViewModel
    @State var reply: QuickReply
    let isNew: Bool
    let onDone: () -> Void
    @State private var values: [String: String] = [:]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(isNew ? BusinessStrings.newReply : reply.title).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4)
                BusinessFieldLabel(text: BusinessStrings.replyTitle)
                BusinessTextField(placeholder: BusinessStrings.replyTitle, text: $reply.title)
                BusinessFieldLabel(text: BusinessStrings.replyShortcut)
                BusinessTextField(placeholder: "/bonjour", text: Binding(get: { reply.shortcut ?? "" }, set: { reply.shortcut = $0.isEmpty ? nil : $0 }))
                BusinessFieldLabel(text: BusinessStrings.replyText)
                BusinessTextField(placeholder: BusinessStrings.replyText, text: $reply.content, multiline: true)

                let variables = RepliesViewModel.variables(in: reply.content)
                if !isNew && !variables.isEmpty {
                    ForEach(variables, id: \.self) { name in
                        BusinessFieldLabel(text: "{\(name)}")
                        BusinessTextField(placeholder: name, text: Binding(get: { values[name] ?? "" }, set: { values[name] = $0 }))
                    }
                    BusinessSecondaryButton(title: BusinessStrings.previewReply, icon: "eye") {
                        Task { await viewModel.render(reply, values: values) }
                    }
                    .padding(.top, 12)
                    if let preview = viewModel.preview {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(preview.content).font(.system(size: 15)).foregroundStyle(ChatColors.primaryText)
                            if !preview.missingVariables.isEmpty {
                                Text(BusinessStrings.missingVariables(preview.missingVariables.joined(separator: ", ")))
                                    .font(.system(size: 13)).foregroundStyle(AppColors.statusWarning)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ChatColors.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(.top, 10)
                        .transition(.opacity.combined(with: .offset(y: 14)))
                    }
                }

                if viewModel.canEdit {
                    HStack(spacing: 10) {
                        if !isNew {
                            BusinessSecondaryButton(title: BusinessStrings.delete, icon: "trash", tint: AppColors.statusDanger) {
                                Task { if await viewModel.deleteReply(reply) { onDone() } }
                            }
                        }
                        BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark", isWorking: viewModel.isSaving) {
                            Task { if await viewModel.saveReply(reply, isNew: isNew) { onDone() } }
                        }
                    }
                    .padding(.top, 18)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 30)
            .animation(.businessEase(0.38), value: viewModel.preview)
        }
        .disabled(!viewModel.canEdit && isNew)
        .onDisappear { viewModel.clearPreview() }
    }
}

/// Name and description; delete / save.
private struct TagEditor: View {
    @ObservedObject var viewModel: RepliesViewModel
    @State var tag: ConversationTag
    let isNew: Bool
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(isNew ? BusinessStrings.newTag : tag.name).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4)
            BusinessFieldLabel(text: BusinessStrings.tagName)
            BusinessTextField(placeholder: BusinessStrings.tagName, text: $tag.name)
            BusinessFieldLabel(text: BusinessStrings.tagDescription)
            BusinessTextField(placeholder: BusinessStrings.tagDescription,
                              text: Binding(get: { tag.description ?? "" }, set: { tag.description = $0.isEmpty ? nil : $0 }))
            HStack(spacing: 10) {
                if !isNew {
                    BusinessSecondaryButton(title: BusinessStrings.delete, icon: "trash", tint: AppColors.statusDanger) {
                        Task { if await viewModel.deleteTag(tag) { onDone() } }
                    }
                }
                BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark", isWorking: viewModel.isSaving) {
                    Task { if await viewModel.saveTag(tag, isNew: isNew) { onDone() } }
                }
            }
            .padding(.top, 18)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }
}
