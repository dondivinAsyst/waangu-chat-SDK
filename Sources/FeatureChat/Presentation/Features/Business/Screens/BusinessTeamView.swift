//
//  BusinessTeamView.swift
//  FeatureChat
//
//  Équipe: the members and, for who may invite, the invitations sent, behind two chips. « … » on
//  a member opens a sheet (change the role, remove); « Inviter un membre » sits at the bottom.
//

import SwiftUI
import WaanguSharedUI

struct BusinessTeamView: View {

    @StateObject private var viewModel: BusinessTeamViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsInvite = false
    @State private var tab: TeamTab = .members
    /// The member whose « … » sheet is open.
    @State private var selectedMember: BusinessMember?

    init(viewModel: BusinessTeamViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    private enum TeamTab: Hashable { case members, invitations }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.teamTitle)
                    .padding(.bottom, -14)
                    .businessRise(0)
                if viewModel.canManageInvitations {
                    chips.businessRise(1)
                }
                BusinessNote(text: BusinessStrings.teamNote(viewModel.business.displayName))
                    .padding(.top, -12)
                    .businessRise(1)
                Group {
                    switch tab {
                    case .members: membersCard
                    case .invitations: invitationsCard
                    }
                }
                .id(tab)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 5)))
                .businessRise(2)
            }
            .padding(.bottom, 8)
            .animation(.businessEase(0.34), value: tab)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            // Only `OWNER` and `ADMIN` invite (backend, 11 Nov).
            if viewModel.canManageInvitations {
                BusinessPrimaryButton(title: BusinessStrings.inviteTitle, icon: "person.badge.plus") {
                    showsInvite = true
                }
                .businessBottomBar()
                .businessRise(3)
            }
        }
        .overlay { if viewModel.isLoading && viewModel.members.isEmpty { BusinessSkeletonPage(kind: .list(rows: 4)) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(isPresented: $showsInvite) {
            InviteMemberView(viewModel: viewModel) { showsInvite = false }
        }
        .sheet(item: $selectedMember) { member in
            MemberActionsSheet(viewModel: viewModel, member: member) { selectedMember = nil }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
        }
        .alert(BusinessStrings.errorTitle, isPresented: errorBinding) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil && !showsInvite && selectedMember == nil },
                set: { if !$0 { viewModel.dismissError() } })
    }

    // MARK: Chips

    private var chips: some View {
        HStack(spacing: 8) {
            chip("\(BusinessStrings.membersSection) · \(viewModel.members.count)", tab: .members)
            chip("\(BusinessStrings.sentInvitations) · \(pendingInvitations.count)", tab: .invitations)
        }
        .padding(.horizontal, 16)
    }

    private func chip(_ label: String, tab target: TeamTab) -> some View {
        let isOn = tab == target
        return Button { tab = target } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(isOn ? Color.white : ChatColors.primaryText)
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(Capsule().fill(isOn ? ChatColors.primary : ChatColors.cardBackground))
                .animation(.easeInOut(duration: 0.3), value: isOn)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Members

    private var membersCard: some View {
        VStack(spacing: 0) {
            if viewModel.members.isEmpty && !viewModel.isLoading {
                emptyText(BusinessStrings.noMembers)
            }
            ForEach(Array(viewModel.members.enumerated()), id: \.element.id) { index, member in
                if index > 0 { Divider().padding(.leading, 68) }
                memberRow(member)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.4), value: viewModel.members.map(\.id))
    }

    private func memberRow(_ member: BusinessMember) -> some View {
        let name = viewModel.displayName(of: member)
        return HStack(spacing: 12) {
            Text(String(name.prefix(1)).uppercased())
                .font(.headline)
                .foregroundStyle(ChatColors.primary)
                .frame(width: 40, height: 40)
                .background(ChatColors.primary.opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body.weight(.semibold)).foregroundStyle(ChatColors.primaryText)
                Text("\(BusinessStrings.role(member.role)) · \(viewModel.placeName(of: member))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
            }
            Spacer()
            if viewModel.canManage(member) {
                Button { selectedMember = member } label: {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(BusinessStrings.moreActions)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 6)
        .padding(.vertical, 8)
        .animation(.businessEase(0.34), value: member.role)
    }

    // MARK: Invitations

    private var pendingInvitations: [BusinessInvitation] { viewModel.invitations }

    private var invitationsCard: some View {
        VStack(spacing: 0) {
            if pendingInvitations.isEmpty && !viewModel.isLoading {
                emptyText(BusinessStrings.noSentInvitations)
            }
            ForEach(Array(pendingInvitations.enumerated()), id: \.element.id) { index, invitation in
                if index > 0 { Divider().padding(.leading, 68) }
                invitationRow(invitation)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.4), value: pendingInvitations.map(\.id))
    }

    /// The server gives no recipient name for a sent invitation: the role and the place say which.
    private func invitationRow(_ invitation: BusinessInvitation) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "envelope")
                .foregroundStyle(ChatColors.primary)
                .frame(width: 40, height: 40)
                .background(ChatColors.primary.opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                // « Employé · Boutique centre-ville »: the invitation names no recipient.
                Text(BusinessStrings.role(invitation.role)).font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                Text([BusinessStrings.role(invitation.role),
                      invitation.locationName.flatMap { $0.isEmpty ? nil : $0 } ?? BusinessStrings.allLocations]
                        .joined(separator: " · "))
                    .font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
            }
            Spacer()
            if invitation.isPending {
                Text(BusinessStrings.invitationPendingBadge)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppColors.statusWarning)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppColors.statusWarning.opacity(0.12), in: Capsule())
            }
            Menu {
                Button(role: .destructive) { Task { await viewModel.cancel(invitation) } } label: {
                    Label(BusinessStrings.cancelInvitation, systemImage: "xmark.circle")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(ChatColors.primary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(BusinessStrings.moreActions)
        }
        .padding(.leading, 16)
        .padding(.trailing, 6)
        .padding(.vertical, 8)
    }

    private func emptyText(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(20)
    }
}

/// « … » on a member: change the role (each role says what it opens) or remove, both in one sheet
/// that moves between its steps.
private struct MemberActionsSheet: View {

    @ObservedObject var viewModel: BusinessTeamViewModel
    let member: BusinessMember
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step = .actions

    private enum Step { case actions, role, remove }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.displayName(of: member)).font(.title3.weight(.semibold))
                Text("\(BusinessStrings.role(member.role)) · \(viewModel.placeName(of: member))")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Group {
                switch step {
                case .actions: actions
                case .role: rolePicker
                case .remove: removeConfirm
                }
            }
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .opacity.combined(with: .move(edge: .trailing)),
                removal: .opacity.combined(with: .move(edge: .leading))))
            Spacer(minLength: 0)
        }
        .padding(20)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .animation(.businessEase(0.36), value: step)
        .disabled(viewModel.isWorking)
    }

    private var actions: some View {
        VStack(spacing: 0) {
            actionRow(BusinessStrings.changeRole, symbol: "person.text.rectangle") { step = .role }
            Divider().padding(.leading, 52)
            actionRow(BusinessStrings.removeMember, symbol: "person.badge.minus", isDestructive: true) { step = .remove }
        }
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
    }

    private var rolePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(BusinessStrings.newRole).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            VStack(spacing: 0) {
                ForEach(Array(TeamRoles.offered(viewModel.assignableRoles).enumerated()), id: \.element) { index, role in
                    if index > 0 { Divider().padding(.leading, 16) }
                    Button {
                        Task {
                            await viewModel.changeRole(of: member, to: role)
                            if viewModel.errorMessage == nil { onDone() }
                        }
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(BusinessStrings.role(role)).font(.body.weight(.semibold))
                                    .foregroundStyle(ChatColors.primaryText)
                                Text(TeamRoles.hint(role))
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            if role == member.role {
                                Image(systemName: "checkmark").foregroundStyle(ChatColors.primary)
                            }
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .disabled(role == member.role)
                }
            }
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
            backButton
            errorLine
        }
    }

    private var removeConfirm: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(BusinessStrings.removeMemberConfirm).font(.body)
            HStack(spacing: 10) {
                Button { step = .actions } label: {
                    Text(BusinessStrings.back)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Capsule().strokeBorder(AppColors.chipBorder, lineWidth: 1.5))
                }
                .buttonStyle(ScaleButtonStyle())
                Button {
                    Task {
                        await viewModel.remove(member)
                        if viewModel.errorMessage == nil { onDone() }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if viewModel.isWorking { ProgressView().tint(.white) }
                        Text(BusinessStrings.removeMember)
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Capsule().fill(AppColors.statusDanger))
                }
                .buttonStyle(ScaleButtonStyle())
            }
            errorLine
        }
    }

    private var backButton: some View {
        Button { step = .actions } label: {
            Label(BusinessStrings.back, systemImage: "chevron.left")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ChatColors.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
        }
        .buttonStyle(ScaleButtonStyle())
    }

    @ViewBuilder
    private var errorLine: some View {
        if let message = viewModel.errorMessage {
            Text(message).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func actionRow(_ title: String, symbol: String, isDestructive: Bool = false,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).frame(width: 28)
                Text(title)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(isDestructive ? AppColors.statusDanger : ChatColors.primaryText)
            .padding(.horizontal, 12)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

/// The roles the design offers (BUSINESS-19.1: owner, admin, staff), with what each one does.
enum TeamRoles {
    static func offered(_ roles: [BusinessRole]) -> [BusinessRole] {
        roles.filter { $0 == .admin || $0 == .staff }
    }

    static func hint(_ role: BusinessRole) -> String {
        switch role {
        case .admin: return BusinessStrings.adminHint
        case .staff: return BusinessStrings.staffHint
        default:     return BusinessStrings.role(role)
        }
    }
}

/// « Inviter un membre » (design v5): who (a contact), the role chips, the place chips
/// (Invite: userId, role, locationId), then « Envoyer l'invitation ».
private struct InviteMemberView: View {

    @ObservedObject var viewModel: BusinessTeamViewModel
    let onDone: () -> Void

    @State private var contact: WaanguContact?
    @State private var query = ""
    @State private var role: BusinessRole = .staff
    @State private var locationId = ""

    private var matches: [WaanguContact] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return Array(viewModel.contacts.prefix(6)) }
        return viewModel.contacts.filter {
            $0.name.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
                || $0.phone.contains(needle)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(BusinessStrings.inviteTitle)
                    .font(.system(size: 22, weight: .semibold))
                    .padding(.horizontal, 4)
                Text(BusinessStrings.inviteReceivesNote)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)

                BusinessFieldLabel(text: BusinessStrings.contactNameOrNumber)
                if let contact {
                    HStack(spacing: 12) {
                        BusinessInitials(name: contact.name.isEmpty ? contact.phone : contact.name)
                        Text(contact.name.isEmpty ? contact.phone : contact.name)
                            .font(.appBody)
                            .foregroundStyle(ChatColors.primaryText)
                        Spacer()
                        Button { self.contact = nil } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(BusinessStrings.remove)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 56)
                    .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.lg, style: .continuous))
                    .transition(.opacity)
                } else {
                    BusinessTextField(placeholder: BusinessStrings.chooseContact, text: $query)
                    VStack(spacing: 0) {
                        if matches.isEmpty {
                            BusinessEmptyText(text: BusinessStrings.noContacts)
                        }
                        ForEach(Array(matches.enumerated()), id: \.element.id) { index, candidate in
                            if index > 0 { BusinessDivider(leading: 68) }
                            Button { contact = candidate } label: {
                                HStack(spacing: 12) {
                                    BusinessInitials(name: candidate.name.isEmpty ? candidate.phone : candidate.name)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(candidate.name.isEmpty ? candidate.phone : candidate.name)
                                            .font(.appCallout)
                                            .foregroundStyle(ChatColors.primaryText)
                                        if !candidate.name.isEmpty {
                                            Text(candidate.phone).font(.appFootnote).foregroundStyle(ChatColors.secondaryText)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                    }
                    .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.lg, style: .continuous))
                    .padding(.top, 8)
                }

                BusinessFieldLabel(text: BusinessStrings.fieldRole)
                BusinessWrapLayout(spacing: 8) {
                    ForEach(TeamRoles.offered(viewModel.invitableRoles), id: \.self) { option in
                        BusinessChip(title: BusinessStrings.role(option), isOn: role == option) { role = option }
                    }
                }
                Text(TeamRoles.hint(role))
                    .font(.appFootnote)
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 4)
                    .padding(.top, 8)
                    .contentTransition(.opacity)

                BusinessFieldLabel(text: BusinessStrings.fieldLocation)
                BusinessWrapLayout(spacing: 8) {
                    BusinessChip(title: BusinessStrings.allLocations, isOn: locationId.isEmpty) { locationId = "" }
                    ForEach(viewModel.locations) { location in
                        BusinessChip(title: location.name, isOn: locationId == location.id) { locationId = location.id }
                    }
                }

                if let message = viewModel.errorMessage {
                    Text(message)
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.statusDanger)
                        .padding(.horizontal, 4)
                        .padding(.top, 12)
                }

                BusinessPrimaryButton(title: BusinessStrings.sendInvitation, icon: "paperplane",
                                      isWorking: viewModel.isWorking) {
                    guard let contact else { return }
                    Task {
                        if await viewModel.invite(contact: contact, role: role,
                                                  locationId: locationId.isEmpty ? nil : locationId) { onDone() }
                    }
                }
                .disabled(contact == nil || viewModel.isWorking)
                .opacity(contact == nil ? 0.5 : 1)
                .padding(.top, 18)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 30)
            .animation(.businessEase(0.3), value: contact?.id)
            .animation(.easeInOut(duration: 0.3), value: role)
        }
        .businessSheetStyle([.large])
        .task {
            await viewModel.loadInviteOptions()
            if let first = TeamRoles.offered(viewModel.invitableRoles).last { role = first }
        }
        .tint(ChatColors.primary)
    }
}
