//
//  MyBusinessesView.swift
//  FeatureChat
//
//  Settings → Mes entreprises (design v5 · M2, and R1 for an account without a business).
//  A switcher of big cards, the waiting invitations, then the full list; with no business,
//  the empty card, the invitations and the account type, and « Créer une entreprise ».
//

import SwiftUI
import WaanguSharedUI

struct MyBusinessesView: View {

    @StateObject private var viewModel: MyBusinessesViewModel
    @StateObject private var invitations: ReceivedInvitationsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let makeFormViewModel: () -> BusinessFormViewModel
    private let onOpen: (BusinessSummary) -> Void

    @State private var showsCreate = false
    @State private var showsMerchantNeeded = false
    @State private var openedInvitation: BusinessInvitation?
    /// The business whose card is centred.
    @State private var selectedId: String?
    @State private var query = ""
    @State private var toast: String?

    /// At most this many dots show at once; they slide with the selection.
    private let maxDots = 5

    init(
        viewModel: MyBusinessesViewModel,
        invitations: ReceivedInvitationsViewModel,
        makeFormViewModel: @escaping () -> BusinessFormViewModel,
        onOpen: @escaping (BusinessSummary) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _invitations = StateObject(wrappedValue: invitations)
        self.makeFormViewModel = makeFormViewModel
        self.onOpen = onOpen
    }

    private var isPersonal: Bool { viewModel.isEmpty }

    var body: some View {
        ScrollViewReader { page in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(Anchor.top)
                    header.businessRise(0)
                    if isPersonal {
                        personal
                    } else if !viewModel.businesses.isEmpty {
                        carousel.businessRise(1)
                        dots.padding(.top, -10).businessRise(2)
                        invitationStrip.businessRise(3)
                        allBusinesses(page: page).businessRise(4)
                    }
                }
                .padding(.bottom, isPersonal ? 120 : 40)
            }
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if isPersonal {
                BusinessFadedBottomBar {
                    BusinessSecondaryButton(title: BusinessStrings.createBusiness, icon: "plus") { tryCreate() }
                }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.businesses.isEmpty {
                BusinessSkeletonPage(kind: .detail)
            } else if let message = viewModel.errorMessage, viewModel.businesses.isEmpty {
                VStack(spacing: 12) {
                    Text(message).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button(BusinessStrings.retry) { Task { await viewModel.reload() } }
                }
                .padding()
            }
        }
        .businessNavigationBar()
        .toolbar {
            if !isPersonal {
                ToolbarItem(placement: .primaryAction) {
                    Button { tryCreate() } label: { Image(systemName: "plus") }
                        .accessibilityLabel(BusinessStrings.createBusiness)
                }
            }
        }
        .task {
            await viewModel.reload()
            await invitations.load()
        }
        .refreshable {
            await viewModel.reload()
            await invitations.load()
        }
        .onChange(of: viewModel.businesses.map(\.id)) { _, ids in
            if selectedId == nil || !ids.contains(selectedId ?? "") { selectedId = ids.first }
        }
        .sheet(isPresented: $showsCreate) {
            CreateBusinessSheet(viewModel: makeFormViewModel()) {
                showsCreate = false
                Task { await viewModel.reload() }
            }
            .businessSheetStyle([.medium, .large])
        }
        .sheet(isPresented: $showsMerchantNeeded) {
            MerchantNeededSheet { showsMerchantNeeded = false }
                .businessSheetStyle([.height(260)])
        }
        .sheet(item: $openedInvitation) { invitation in
            InvitationSheet(invitation: invitation, isWorking: invitations.isWorking,
                            onDecline: { decide(invitation, accept: false) },
                            onAccept: { decide(invitation, accept: true) })
                .businessSheetStyle([.height(470), .large])
        }
        .businessToast($toast)
        .tint(ChatColors.primary)
    }

    private enum Anchor: Hashable { case top }

    private var selectedIndex: Int {
        viewModel.businesses.firstIndex { $0.id == selectedId } ?? 0
    }

    private var totalLabel: String {
        "\(viewModel.businesses.count)\(viewModel.hasMore ? "+" : "")"
    }

    // MARK: Header

    /// « Business » over « Mes entreprises », and « 2 / 5 » on the right.
    private var header: some View {
        HStack(alignment: .bottom) {
            BusinessScreenHeader(title: BusinessStrings.myBusinessesTitle)
                .padding(.bottom, -4)
            if !isPersonal, !viewModel.businesses.isEmpty {
                Text("\(selectedIndex + 1) / \(totalLabel)")
                    .font(.system(size: 14, weight: .medium).monospacedDigit())
                    .foregroundStyle(ChatColors.secondaryText)
                    .contentTransition(.numericText(value: Double(selectedIndex)))
                    .animation(.businessEase(0.34), value: selectedIndex)
                    .padding(.trailing, 20)
                    .padding(.bottom, 16)
            }
        }
    }

    // MARK: Carousel

    /// 340 pt cards, 12 pt apart, snapping to the centre; the neighbours sit smaller and paler.
    private var carousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
                ForEach(viewModel.businesses) { business in
                    BusinessPassCard(business: business) { onOpen(business) }
                        .containerRelativeFrame(.horizontal) { width, _ in width - 62 }
                        .scrollTransition(.interactive, axis: .horizontal) { card, phase in
                            card
                                .scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
                                .opacity(phase.isIdentity ? 1 : 0.6)
                        }
                        .id(business.id)
                        .task { await viewModel.loadMoreIfNeeded(current: business) }
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, 2)
            .padding(.bottom, 20)
        }
        .contentMargins(.horizontal, 31, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $selectedId)
        .accessibilityLabel(BusinessStrings.myBusinessesTitle)
    }

    // MARK: Dots

    private var dots: some View {
        let count = viewModel.businesses.count
        let start = min(max(0, selectedIndex - maxDots / 2), max(0, count - maxDots))
        let window = Array(start..<min(count, start + maxDots))
        return HStack(spacing: 4) {
            ForEach(window, id: \.self) { index in
                Button { select(viewModel.businesses[index].id) } label: {
                    Capsule()
                        .fill(index == selectedIndex ? ChatColors.primary : AppColors.chipBorder)
                        .frame(width: index == selectedIndex ? 20 : 8, height: 8)
                        .padding(.horizontal, 3)
                        .frame(height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.businesses[index].displayName)
                .accessibilityAddTraits(index == selectedIndex ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .opacity(count > 1 ? 1 : 0)
        .animation(.businessEase(0.3), value: selectedIndex)
    }

    // MARK: Invitation strip

    /// « N invitation(s) en attente · Rejoindre l'équipe d'une entreprise », opening the first one.
    @ViewBuilder
    private var invitationStrip: some View {
        if let first = invitations.invitations.first {
            Button { openedInvitation = first } label: {
                HStack(spacing: 12) {
                    Image(systemName: "envelope")
                        .font(.system(size: 18))
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(BusinessStrings.invitationsPending(invitations.invitations.count))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ChatColors.primaryText)
                        Text(BusinessStrings.joinTeamRow)
                            .font(.system(size: 13))
                            .foregroundStyle(ChatColors.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
            }
            .buttonStyle(ScaleButtonStyle())
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    // MARK: Full list

    private func allBusinesses(page: ScrollViewProxy) -> some View {
        let rows = viewModel.businesses(matching: query)
        return VStack(alignment: .leading, spacing: 0) {
            Text(BusinessStrings.allBusinesses(totalLabel))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
                .padding(.horizontal, 32)
                .padding(.top, 12)
                .padding(.bottom, 6)
            if viewModel.showsSearch {
                searchField
                    .padding(.bottom, 10)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, business in
                    if index > 0 { BusinessDivider() }
                    Button {
                        select(business.id)
                        withAnimation(.businessEase(0.5)) { page.scrollTo(Anchor.top, anchor: .top) }
                    } label: {
                        BusinessListRow(business: business, isCurrent: business.id == selectedId)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .task { await viewModel.loadMoreIfNeeded(current: business) }
                }
                if rows.isEmpty {
                    BusinessEmptyText(text: BusinessStrings.noMatchingBusiness)
                }
            }
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
            .padding(.horizontal, 16)
            .animation(.businessEase(0.4), value: rows.map(\.id))
        }
        .animation(.businessEase(0.45), value: viewModel.showsSearch)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
            TextField(BusinessStrings.searchMyBusinesses, text: $query)
                .font(.system(size: 16))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(ChatColors.cardBackground, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
        .padding(.horizontal, 16)
    }

    // MARK: Personal account (R1)

    private var personal: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                Image(systemName: "storefront")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundStyle(ChatColors.primary)
                Text(BusinessStrings.noBusinessYet)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                    .padding(.top, 10)
                Text(BusinessStrings.noBusinessYetDetail)
                    .font(.system(size: 15))
                    .lineSpacing(4)
                    .foregroundStyle(ChatColors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .padding(.horizontal, 20)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .businessRise(1)

            BusinessSectionTitle(title: BusinessStrings.invitationsCount(invitations.invitations.count))
                .businessRise(2)
            BusinessRowsCard {
                if invitations.invitations.isEmpty {
                    BusinessEmptyText(text: invitations.notice ?? BusinessStrings.invitationsEmpty)
                }
                ForEach(Array(invitations.invitations.enumerated()), id: \.element.id) { index, invitation in
                    if index > 0 { BusinessDivider() }
                    Button { openedInvitation = invitation } label: {
                        HStack(spacing: 12) {
                            BusinessInitials(name: invitation.businessName, size: 44)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(invitation.businessName)
                                    .font(.system(size: 16))
                                    .foregroundStyle(ChatColors.primaryText)
                                Text(BusinessStrings.invitesYouAs(BusinessStrings.role(invitation.role),
                                                                  location: invitation.locationName))
                                    .font(.system(size: 13))
                                    .foregroundStyle(ChatColors.secondaryText)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
            .animation(.businessEase(0.45), value: invitations.invitations.map(\.id))
            .businessRise(2)

            BusinessSectionTitle(title: BusinessStrings.yourAccount).businessRise(3)
            BusinessRowsCard {
                BusinessRow(title: BusinessStrings.accountType,
                            value: viewModel.canCreate ? BusinessStrings.accountMerchant : BusinessStrings.accountPersonal,
                            showsChevron: false)
            }
            .businessRise(3)
            BusinessNote(text: BusinessStrings.accountTypeNote).businessRise(3)
        }
    }

    // MARK: Actions

    private func select(_ id: String) {
        withAnimation(.businessEase(0.5)) { selectedId = id }
    }

    /// A merchant gets the form; anyone else is told why not (the server answers 403 anyway).
    private func tryCreate() {
        if viewModel.canCreate { showsCreate = true } else { showsMerchantNeeded = true }
    }

    private func decide(_ invitation: BusinessInvitation, accept: Bool) {
        Task {
            if accept { await invitations.accept(invitation) } else { await invitations.decline(invitation) }
            openedInvitation = nil
            toast = invitations.errorMessage ?? invitations.notice
            if accept { await viewModel.reload() }
        }
    }
}

// MARK: - Card

/// `.pass`: radius 28, soft shadow; a 106 pt cover darkening at the bottom, the 60 pt logo over
/// it, the name (21/600), « role · category », and « Ouvrir l'espace » (48 pt).
private struct BusinessPassCard: View {
    let business: BusinessSummary
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                LinearGradient(colors: [ChatColors.primary.opacity(0.18), ChatColors.primary.opacity(0.4)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                LinearGradient(stops: [.init(color: .black.opacity(0.05), location: 0.3),
                                       .init(color: .black.opacity(0.55), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .frame(height: 106)
            VStack(alignment: .leading, spacing: 0) {
                BusinessLogo(urlString: business.logoURL, name: business.displayName, size: 60, radius: 18, ring: 4)
                    .shadow(color: .black.opacity(0.14), radius: 7, y: 6)
                    .padding(.top, -30)
                HStack(spacing: 6) {
                    Text(business.displayName)
                        .font(.system(size: 21, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(ChatColors.primaryText)
                        .lineLimit(1)
                    if business.isVerified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(ChatColors.primary)
                            .accessibilityLabel(BusinessStrings.verified)
                    }
                }
                .padding(.top, 10)
                Text(meta)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .lineLimit(1)
                    .padding(.top, 1)
                Button(action: onOpen) {
                    HStack(spacing: 8) {
                        Text(BusinessStrings.openSpace)
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Capsule().fill(ChatColors.primary))
                    .shadow(color: ChatColors.primary.opacity(0.26), radius: 8, y: 6)
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(.top, 16)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
        }
        .background(ChatColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 1, y: 1)
        .shadow(color: ChatColors.primary.opacity(0.12), radius: 17, y: 14)
    }

    private var meta: String {
        [business.role.map { BusinessStrings.role($0) }, business.category].compactMap { $0 }.filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}

/// `.lrow`: a 36 pt logo (radius 12), the name and the role, a dot on the centred one.
private struct BusinessListRow: View {
    let business: BusinessSummary
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 12) {
            BusinessLogo(urlString: business.logoURL, name: business.displayName, size: 36, radius: 12, ring: 0)
            VStack(alignment: .leading, spacing: 0) {
                Text(business.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                    .lineLimit(1)
                if let role = business.role {
                    Text(BusinessStrings.role(role))
                        .font(.system(size: 12.5))
                        .foregroundStyle(ChatColors.secondaryText)
                }
            }
            Spacer()
            Circle()
                .fill(isCurrent ? ChatColors.primary : Color.clear)
                .frame(width: 8, height: 8)
                .scaleEffect(isCurrent ? 1 : 0.4)
                .animation(.businessEase(0.3), value: isCurrent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

/// A business logo, or its initials on the design's pale blue when there is none.
private struct BusinessLogo: View {
    let urlString: String?
    let name: String
    let size: CGFloat
    let radius: CGFloat
    let ring: CGFloat

    var body: some View {
        let placeholder = Text(BusinessInitials.initials(of: name))
            .font(.system(size: size * 0.3, weight: .semibold))
            .foregroundStyle(ChatColors.primary)
            .frame(width: size, height: size)
            .background(ChatColors.primary.opacity(0.14))
        return Group {
            if let url = urlString.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .background(ChatColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(ChatColors.cardBackground, lineWidth: ring)
        )
        .accessibilityHidden(true)
    }
}

// MARK: - Sheets

/// « Nouvelle entreprise »: the name, the category chips, « Annuler » and « Créer l'entreprise ».
private struct CreateBusinessSheet: View {
    @StateObject private var viewModel: BusinessFormViewModel
    let onDone: () -> Void

    init(viewModel: BusinessFormViewModel, onDone: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onDone = onDone
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(BusinessStrings.newBusiness)
                    .font(.system(size: 22, weight: .semibold))
                    .padding(.horizontal, 4)
                Text(BusinessStrings.newBusinessDetail)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                    .padding(.bottom, 14)
                Text(BusinessStrings.businessNameLabel)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 6)
                BusinessTextField(placeholder: BusinessStrings.businessNamePlaceholder, text: $viewModel.displayName)
                if !viewModel.categories.isEmpty {
                    Text(BusinessStrings.fieldCategory)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ChatColors.secondaryText)
                        .padding(.horizontal, 4)
                        .padding(.top, 14)
                        .padding(.bottom, 8)
                    FlowChips(items: viewModel.categories.map { ($0.code, $0.name) }, selection: $viewModel.category)
                }
                if let message = viewModel.errorMessage {
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.statusDanger)
                        .padding(.horizontal, 4)
                        .padding(.top, 10)
                }
                BusinessButtonPair(
                    secondary: BusinessSecondaryButton(title: BusinessStrings.cancel, icon: "xmark", action: onDone),
                    primary: BusinessPrimaryButton(title: BusinessStrings.createTheBusiness, icon: "checkmark",
                                                   isWorking: viewModel.isSaving) {
                        Task { if await viewModel.submit() { onDone() } }
                    })
                    .disabled(!viewModel.canSubmit)
                    .padding(.top, 18)
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
        .task { await viewModel.load() }
        .tint(ChatColors.primary)
    }
}

/// Chips that wrap onto as many lines as needed.
private struct FlowChips: View {
    let items: [(String, String)]
    @Binding var selection: String

    var body: some View {
        BusinessWrapLayout(spacing: 8) {
            ForEach(items, id: \.0) { code, name in
                BusinessChip(title: name, isOn: selection == code) { selection = code }
            }
        }
    }
}

/// « Compte marchand nécessaire » and « Compris ».
private struct MerchantNeededSheet: View {
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(BusinessStrings.merchantNeeded)
                .font(.system(size: 20, weight: .semibold))
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
            Text(BusinessStrings.merchantNeededDetail)
                .font(.system(size: 15))
                .lineSpacing(4)
                .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                .padding(.horizontal, 4)
            BusinessPrimaryButton(title: BusinessStrings.understood, icon: "checkmark", action: onClose)
                .padding(.top, 16)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }
}

/// An invitation: who, the proposed role and place, what accepting means, Refuser / Accepter.
private struct InvitationSheet: View {
    let invitation: BusinessInvitation
    let isWorking: Bool
    let onDecline: () -> Void
    let onAccept: () -> Void

    private var role: String { BusinessStrings.role(invitation.role) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                BusinessInitials(name: invitation.businessName, size: 52)
                VStack(alignment: .leading, spacing: 0) {
                    Text(invitation.businessName.isEmpty ? BusinessStrings.joinTeamTitle : invitation.businessName)
                        .font(.system(size: 20, weight: .semibold))
                    Text(BusinessStrings.proposedRole(role, location: invitation.locationName))
                        .font(.system(size: 14))
                        .foregroundStyle(ChatColors.secondaryText)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 14)

            VStack(spacing: 0) {
                info("plus.square.on.square", BusinessStrings.inviteAddsTitle, BusinessStrings.inviteAddsDetail)
                BusinessDivider(leading: 50)
                info("lock", BusinessStrings.inviteLimitedTitle(role), BusinessStrings.inviteLimitedDetail)
                BusinessDivider(leading: 50)
                info("rectangle.portrait.and.arrow.right", BusinessStrings.inviteFreeTitle, BusinessStrings.inviteFreeDetail)
            }
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.decline, icon: "xmark",
                                                   tint: AppColors.statusDanger, action: onDecline),
                primary: BusinessPrimaryButton(title: BusinessStrings.accept, icon: "checkmark",
                                               isWorking: isWorking, action: onAccept))
                .disabled(isWorking)
                .padding(.top, 16)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }

    private func info(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(ChatColors.primary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(ChatColors.primaryText)
                Text(detail).font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
