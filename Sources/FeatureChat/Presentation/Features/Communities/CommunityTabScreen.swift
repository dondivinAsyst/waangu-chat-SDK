//
//  CommunityTabScreen.swift
//  FeatureChat
//
//  The communities tab. The NavigationStack belongs to CommunitiesTabView —
//  this screen is its root content and must not nest another one.
//

import SwiftUI
import WaanguSharedUI
import WaanguCoreKit

@available(iOS 16.0, *)
struct CommunityTabScreen: View {

    @StateObject private var viewModel: CommunitiesViewModel
    let onNavigate: (CommunitiesTabRoute) -> Void

    @State private var showCreateIntro = false

    init(
        viewModel: CommunitiesViewModel,
        onNavigate: @escaping (CommunitiesTabRoute) -> Void
    ) {
        self._viewModel = StateObject(wrappedValue: viewModel)
        self.onNavigate = onNavigate
    }

    var body: some View {
        List {
            if viewModel.isLoading {
                Section { loadingRow() }
            } else if viewModel.isEmpty {
                Section {
                    emptyState()
                        // The picture band runs edge to edge; the text and
                        // buttons below keep their own margins.
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                }
                .listRowBackground(Color.clear)
                .listSectionSeparator(.hidden)
                .modifier(EdgeToEdgeSection())
            } else {
                ForEach(viewModel.communities) { community in
                    communitySection(community)
                }
            }
        }
        .listStyle(.insetGrouped)
        // Empty: the picture band is pinned to the top of the screen, from the
        // very top edge, with the large title over it. It fades out at its
        // bottom only.
        .scrollContentBackground(viewModel.isEmpty && !viewModel.isLoading ? .hidden : .automatic)
        .background(alignment: .top) {
            if viewModel.isEmpty && !viewModel.isLoading {
                // Colour in the atmosphere, not on the components: a pale tint
                // of the brand blue at the top, fading to the neutral ground
                // (reference-grade-mobile-ui §1.2).
                ZStack(alignment: .top) {
                    Color(.systemGroupedBackground)
                    LinearGradient(
                        colors: [ChatColors.primary.opacity(0.10), ChatColors.primary.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 380)
                }
                .ignoresSafeArea()
                .transition(.opacity)
            }
        }
        .navigationTitle(t(ChatTranslationKeys.COMMUNITIES_TITLE))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                addMenu()
            }
        }
        .refreshable { await viewModel.refresh() }
        .onAppear { viewModel.onAppear() }
        .customAlert(
            title: common("error"),
            message: viewModel.errorMessage,
            isPresented: .init(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.dismissError() } }
            ),
            okTitle: common("ok"),
            animation: .smooth,
            onDismiss: { viewModel.dismissError() }
        )
        .chatAppearanceSheet(isPresented: $showCreateIntro) {
            CommunityCreateFlowSheet(
                viewModel: viewModel,
                onCreated: { community in
                    showCreateIntro = false
                    onNavigate(.communityDetail(communityId: community.id))
                },
                onDismiss: { showCreateIntro = false }
            )
        }
    }

    // MARK: - Sections

    /// One community: its name with a way into the detail, then the rooms it
    /// holds — announcements first, as the server returns them.
    @ViewBuilder
    private func communitySection(_ community: Community) -> some View {
        Section {
            ForEach(previewGroups(of: community)) { group in
                Button {
                    onNavigate(.communityDetail(communityId: community.id))
                } label: {
                    CommunityGroupRow(
                        group: group,
                        canWrite: group.canWrite(as: community.myRole),
                        preview: viewModel.preview(for: group),
                        translationService: viewModel.translationService
                    )
                }
                .buttonStyle(.plain)
            }
        } header: {
            HStack {
                Text(community.name)
                    .font(.headline)
                    .textCase(nil)
                    .foregroundStyle(ChatColors.primaryText)

                Spacer()

                Button(t(ChatTranslationKeys.COMMUNITIES_SEE_ALL)) {
                    onNavigate(.communityDetail(communityId: community.id))
                }
                .font(.subheadline.weight(.semibold))
                .textCase(nil)
                .foregroundStyle(ChatColors.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(ChatColors.primary.opacity(0.12))
                .clipShape(Capsule())
            }
        }
    }

    /// Announcements plus the first few groups. The rest is behind "See all" —
    /// a community with forty groups must not push the next one off the screen.
    private func previewGroups(of community: Community) -> [CommunityGroupSummary] {
        Array(community.groups.prefix(4))
    }

    // MARK: - Rows

    @ViewBuilder
    private func loadingRow() -> some View {
        HStack(spacing: 10) {
            ProgressView()
            Text(t(ChatTranslationKeys.COMMUNITIES_LOADING))
                .foregroundStyle(.secondary)
        }
    }

    /// No community yet: the shape of what will appear, what it is, and both
    /// ways in, so the tab is never a dead end (reference-grade-mobile-ui §4).
    /// The same preview opens the create-community sheet.
    @ViewBuilder
    private func emptyState() -> some View {
        VStack(spacing: 0) {
            CommunityPreviewStack()
                .frame(maxWidth: 320)
                .padding(.horizontal, 36)
                .padding(.top, 8)
                .frame(maxWidth: .infinity)
                .staggeredAppear(0)

            VStack(spacing: 10) {
                Text(t(ChatTranslationKeys.COMMUNITIES_EMPTY_TITLE))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(ChatColors.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(t(ChatTranslationKeys.COMMUNITIES_EMPTY_SUBTITLE))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 32)
            .padding(.top, 28)
            .staggeredAppear(1)

            // One filled action; joining is the quiet secondary path (§1.5).
            VStack(spacing: 4) {
                Button {
                    showCreateIntro = true
                } label: {
                    Label(t(ChatTranslationKeys.COMMUNITIES_NEW), systemImage: "plus")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(ChatColors.primary, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(ScaleButtonStyle())

                Button {
                    onNavigate(.joinCommunity)
                } label: {
                    Label(t(ChatTranslationKeys.COMMUNITIES_JOIN_WITH_CODE), systemImage: "key")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .staggeredAppear(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    /// Both ways in, where iOS puts them: the navigation bar, not stacked at the
    /// bottom of the list.
    @ViewBuilder
    private func addMenu() -> some View {
        Menu {
            Button {
                showCreateIntro = true
            } label: {
                Label(t(ChatTranslationKeys.COMMUNITIES_NEW), systemImage: "person.3")
            }

            Button {
                onNavigate(.joinCommunity)
            } label: {
                Label(t(ChatTranslationKeys.COMMUNITIES_JOIN_WITH_CODE), systemImage: "key")
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ChatColors.primary)
        }
    }

    private func t(_ key: String, args: [String] = []) -> String {
        viewModel.translationService?
            .resolve(key: key, module: ChatTranslationKeys.MODULE, args: args).value ?? key
    }

    /// Shared strings live in the common module, not the chat one.
    private func common(_ key: String) -> String {
        viewModel.translationService?.resolve(key: key, module: ChatTranslationKeys.COMMON_MODULE).value ?? key.capitalized
    }

}


/// Removes the inset list's side margin from one section, so its content can
/// run edge to edge.
@available(iOS 16.0, *)
private struct EdgeToEdgeSection: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.listSectionMargins(.horizontal, 0)
        } else {
            content
        }
    }
}
