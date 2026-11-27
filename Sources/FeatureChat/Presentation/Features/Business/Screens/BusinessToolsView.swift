//
//  BusinessToolsView.swift
//  FeatureChat
//
//  « Accueil » of one business (design v5 · M3; R2 for the Employé role). Header, the « À traiter »
//  card that leads to the team inbox, the Vitrine and Équipe tiles, then the Vitrine, Service
//  client and Entreprise sections. Each tool shows only to the roles that can use it
//  (`BusinessToolsViewModel`); pausing sits behind « … ».
//

import SwiftUI
import WaanguSharedUI

struct BusinessToolsView: View {

    @StateObject private var viewModel: BusinessToolsViewModel
    @StateObject private var visibility: BusinessVisibilityViewModel
    private let onNavigate: (BusinessRoute) -> Void
    /// Builds the « Profil de l'entreprise » sheet's model; `nil` falls back to the profile route.
    private let makeProfileViewModel: (() -> BusinessFormViewModel)?

    @State private var showsPauseSheet = false
    @State private var showsProfileSheet = false
    @State private var toast: String?

    init(viewModel: BusinessToolsViewModel, visibility: BusinessVisibilityViewModel,
         makeProfileViewModel: (() -> BusinessFormViewModel)? = nil,
         onNavigate: @escaping (BusinessRoute) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _visibility = StateObject(wrappedValue: visibility)
        self.makeProfileViewModel = makeProfileViewModel
        self.onNavigate = onNavigate
    }

    private var business: BusinessSummary { viewModel.business }
    /// Owner and admin manage the business; an Employé gets the answering tools only (R2).
    private var manages: Bool { business.role?.allows(.manageInvitations) ?? false }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header.businessRise(0)
                stateBanner
                if viewModel.showsTeamInbox { toDoCard.businessRise(1) }
                if manages {
                    tiles.padding(.top, 12).businessRise(2)
                    storefrontSection.businessRise(3)
                    customerServiceSection.businessRise(4)
                    businessSection.businessRise(4)
                } else {
                    staffSection.businessRise(2)
                }
            }
            .padding(.bottom, 40)
            .animation(.businessEase(0.4), value: viewModel.isPaused)
        }
        .businessPage()
        .businessNavigationBar()
        .toolbar {
            if viewModel.canPause && !viewModel.isSuspended {
                ToolbarItem(placement: .primaryAction) {
                    Button { showsPauseSheet = true } label: { Image(systemName: "ellipsis") }
                        .accessibilityLabel(BusinessStrings.moreActions)
                }
            }
        }
        .task {
            await viewModel.load()
            if manages { await visibility.load() }
        }
        .refreshable {
            await viewModel.load()
            if manages { await visibility.load() }
        }
        .sheet(isPresented: $showsPauseSheet) {
            pauseSheet.businessSheetStyle([.height(250)])
        }
        .sheet(isPresented: $showsProfileSheet) {
            if let makeProfileViewModel {
                BusinessProfileSheet(
                    viewModel: makeProfileViewModel(),
                    fallbackLogoURL: business.logoURL,
                    onClose: { showsProfileSheet = false },
                    onSaved: {
                        showsProfileSheet = false
                        toast = BusinessStrings.profileSaved
                        Task { await viewModel.load() }
                    })
                .businessSheetStyle([.height(560), .large])
            }
        }
        .onChange(of: viewModel.notice) { _, notice in
            if let notice { toast = notice; viewModel.dismissNotice() }
        }
        .onChange(of: visibility.errorMessage) { _, message in
            if let message { toast = message; visibility.dismissError() }
        }
        .alert(BusinessStrings.errorTitle, isPresented: errorBinding) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .businessToast($toast)
        .tint(ChatColors.primary)
    }

    // MARK: Header

    /// 52 pt logo (radius 15, white ring), the name (26/600), the role and the « En pause » badge.
    private var header: some View {
        HStack(spacing: 14) {
            logo
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(business.displayName)
                        .font(.system(size: 26, weight: .semibold))
                        .tracking(-0.5)
                        .foregroundStyle(ChatColors.primaryText)
                        .lineLimit(2)
                    if business.isVerified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(ChatColors.primary)
                            .accessibilityLabel(BusinessStrings.verified)
                    }
                }
                HStack(spacing: 10) {
                    if let role = business.role {
                        Text(BusinessStrings.role(role))
                    }
                    if viewModel.isPaused == true && !viewModel.isSuspended {
                        HStack(spacing: 6) {
                            Circle().fill(AppColors.statusWarning).frame(width: 8, height: 8)
                            Text(BusinessStrings.pausedBadge)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(AppColors.statusWarning)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.6, anchor: .leading)))
                    }
                }
                .font(.system(size: 14))
                .foregroundStyle(ChatColors.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 16)
    }

    private var logo: some View {
        let placeholder = Text(BusinessInitials.initials(of: business.displayName))
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(ChatColors.primary)
            .frame(width: 52, height: 52)
            .background(ChatColors.primary.opacity(0.14))
        return Group {
            if let url = business.logoURL.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(ChatColors.cardBackground, lineWidth: 3))
        .accessibilityHidden(true)
    }

    /// Suspended (the platform's decision) wins over paused (the owner's).
    @ViewBuilder
    private var stateBanner: some View {
        if viewModel.isSuspended {
            banner(BusinessStrings.suspendedBanner, symbol: "exclamationmark.triangle.fill")
        } else if viewModel.isPaused == true {
            banner(BusinessStrings.pausedBanner, symbol: "pause.circle.fill")
        }
    }

    private func banner(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(AppColors.statusWarning)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AppColors.statusWarning.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: À traiter

    /// Pale blue card (radius 26, 8 pt inset): « À traiter », then the inbox row (46 pt).
    private var toDoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(BusinessStrings.toDo)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ChatColors.primary)
                .padding(.horizontal, 10)
                .padding(.top, 6)
                .padding(.bottom, 8)
            Button { onNavigate(.teamInbox(business)) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bubble.left")
                        .font(.system(size: 18))
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(ChatColors.primary.opacity(0.12)))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(BusinessStrings.teamInboxTitle)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(ChatColors.primaryText)
                        if let count = viewModel.inboxDiscussionCount {
                            Text(BusinessStrings.discussionCount(count))
                                .font(.system(size: 13).monospacedDigit())
                                .foregroundStyle(ChatColors.secondaryText)
                                .contentTransition(.numericText(value: Double(count)))
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.leading, 16)
                .padding(.trailing, 14)
                .padding(.vertical, 14)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: ChatColors.primary.opacity(0.08), radius: 7, y: 4)
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(8)
        .background(ChatColors.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.34), value: viewModel.inboxDiscussionCount)
    }

    // MARK: Tiles

    /// Two white tiles (radius 22, 14 pt inset, at least 96 pt): Vitrine and Équipe.
    private var tiles: some View {
        HStack(spacing: 12) {
            tile(BusinessStrings.vitrineTile, icon: "storefront",
                 detail: visibility.storefrontPublished.map { $0 ? BusinessStrings.published : BusinessStrings.notPublished },
                 detailTint: visibility.storefrontPublished == true ? ChatColors.primary : ChatColors.secondaryText,
                 route: .storefront(business))
            if viewModel.showsTeam {
                tile(BusinessStrings.teamTile, icon: "person.2", detail: BusinessStrings.toolsTeam,
                     detailTint: ChatColors.secondaryText, route: .team(business))
            }
        }
        .padding(.horizontal, 16)
    }

    private func tile(_ title: String, icon: String, detail: String?, detailTint: Color,
                      route: BusinessRoute) -> some View {
        Button { onNavigate(route) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundStyle(ChatColors.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(ChatColors.primaryText)
                    if let detail {
                        Text(detail)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(detailTint)
                            .lineLimit(1)
                            .contentTransition(.opacity)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .padding(14)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .animation(.easeInOut(duration: 0.3), value: detail)
    }

    // MARK: Sections

    private var storefrontSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.sectionStorefront)
            BusinessRowsCard {
                homeRow(BusinessStrings.rowProfile, icon: "building.2") {
                    if makeProfileViewModel != nil { showsProfileSheet = true } else { onNavigate(.profile(business)) }
                }
                BusinessDivider()
                homeRow(BusinessStrings.rowLocationsHours, icon: "mappin.and.ellipse", route: .locations(business))
                if viewModel.canPublishStorefront {
                    BusinessDivider()
                    switchRow(BusinessStrings.storefrontPublished, icon: "storefront",
                              isOn: visibility.storefrontPublished ?? false) { on in
                        Task { await visibility.setStorefront(published: on) }
                    }
                    BusinessDivider()
                    // Listing needs a published storefront.
                    switchRow(BusinessStrings.inDirectory, icon: "magnifyingglass",
                              isOn: visibility.directoryListed ?? false) { on in
                        Task { await visibility.setDirectory(listed: on) }
                    }
                    .disabled(visibility.storefrontPublished != true)
                }
                BusinessDivider()
                homeRow(BusinessStrings.rowContactLink, icon: "qrcode", route: .contactLink(business))
                BusinessDivider()
                homeRow(BusinessStrings.shareInConversation, icon: "square.and.arrow.up", route: .share(business))
            }
        }
    }

    private var customerServiceSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.sectionCustomerService)
            BusinessRowsCard {
                homeRow(BusinessStrings.autoMessagesTitle, icon: "clock.arrow.circlepath", route: .autoMessages(business))
                BusinessDivider()
                homeRow(BusinessStrings.repliesAndTags, icon: "text.bubble", route: .replies(business))
                BusinessDivider()
                homeRow(BusinessStrings.inboxViewsTitle, icon: "line.3.horizontal.decrease.circle", route: .inboxViews(business))
                BusinessDivider()
                homeRow(BusinessStrings.customersTitle, icon: "person.crop.rectangle.stack", route: .customers(business))
                BusinessDivider()
                homeRow(BusinessStrings.assistantTitle, icon: "sparkles", route: .assistant(business))
            }
        }
    }

    private var businessSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.sectionBusiness)
            BusinessRowsCard {
                homeRow(BusinessStrings.verificationTitle, icon: "checkmark.seal",
                        value: business.isVerified ? BusinessStrings.verified : nil, route: .verification(business))
                BusinessDivider()
                homeRow(BusinessStrings.accessDevicesTitle, icon: "iphone.and.arrow.forward", route: .access(business))
                if viewModel.canViewStatistics {
                    BusinessDivider()
                    homeRow(BusinessStrings.toolsStatistics, icon: "chart.bar", route: .statistics(business))
                }
                BusinessDivider()
                homeRow(BusinessStrings.postsTitle, icon: "megaphone", value: BusinessStrings.postsValue,
                        route: .posts(business))
                if viewModel.canViewConnection {
                    BusinessDivider()
                    homeRow(BusinessStrings.toolsConnection, icon: "link", route: .connection(business))
                }
            }
        }
    }

    /// R2 · an Employé answers customers: quick replies (use only), sharing, the contact link.
    private var staffSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            BusinessSectionTitle(title: BusinessStrings.sectionToAnswer)
            BusinessRowsCard {
                BusinessRowButton(icon: "text.bubble", title: BusinessStrings.quickReplies,
                                  subtitle: BusinessStrings.useOnly) { onNavigate(.replies(business)) }
                BusinessDivider()
                BusinessRowButton(icon: "square.and.arrow.up", title: BusinessStrings.shareInConversation) {
                    onNavigate(.share(business))
                }
                BusinessDivider()
                BusinessRowButton(icon: "qrcode", title: BusinessStrings.rowContactLink) {
                    onNavigate(.contactLink(business))
                }
            }
            BusinessNote(text: BusinessStrings.staffNote)
        }
    }

    /// `.row` of the home: 46 pt, a 28 pt icon column, 16 pt text, grey value, chevron.
    private func homeRow(_ title: String, icon: String, value: String? = nil, route: BusinessRoute) -> some View {
        homeRow(title, icon: icon, value: value) { onNavigate(route) }
    }

    private func homeRow(_ title: String, icon: String, value: String? = nil,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(ChatColors.primary)
                    .frame(width: 28)
                Text(title)
                    .font(.system(size: 16))
                    .foregroundStyle(ChatColors.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if let value {
                    Text(value)
                        .font(.system(size: 15))
                        .foregroundStyle(ChatColors.secondaryText)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
    }

    /// A 46 pt row whose trailing control is the design's 51 × 31 switch.
    private func switchRow(_ title: String, icon: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(ChatColors.primary)
                .frame(width: 28)
            Toggle(title, isOn: Binding(get: { isOn }, set: set))
                .font(.system(size: 16))
                .foregroundStyle(ChatColors.primaryText)
                .tint(ChatColors.primary)
        }
        .padding(.horizontal, 16)
        .frame(height: 46)
        .disabled(visibility.isWorking)
    }

    // MARK: Pause

    /// « … »: the business name, what pausing does, « Annuler » and the pause or resume action.
    private var pauseSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(business.displayName)
                .font(.system(size: 20, weight: .semibold))
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
            Text(BusinessStrings.pauseSheetDetail)
                .font(.system(size: 15))
                .lineSpacing(4)
                .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                .padding(.horizontal, 4)
            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.cancel) { showsPauseSheet = false },
                primary: BusinessPrimaryButton(
                    title: viewModel.isPaused == true ? BusinessStrings.resume : BusinessStrings.pause,
                    icon: viewModel.isPaused == true ? "play.fill" : "pause.fill",
                    isWorking: viewModel.isWorking) {
                        Task {
                            await viewModel.setPaused(viewModel.isPaused != true)
                            showsPauseSheet = false
                        }
                    })
                .padding(.top, 16)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
    }
}
