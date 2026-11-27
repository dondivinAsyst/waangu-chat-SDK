//
//  AccessDevicesView.swift
//  FeatureChat
//
//  « Accès et appareils » (design v5 · S4): who answers on behalf of the business (the team's
//  members, read-only here, « Gérer dans Équipe »), then my devices (no delete: no route).
//

import SwiftUI
import WaanguSharedUI

struct AccessDevicesView: View {

    @StateObject private var viewModel: AccessDevicesViewModel
    @StateObject private var team: BusinessTeamViewModel
    private let onOpenTeam: () -> Void

    init(viewModel: AccessDevicesViewModel, team: BusinessTeamViewModel, onOpenTeam: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _team = StateObject(wrappedValue: team)
        self.onOpenTeam = onOpenTeam
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.accessDevicesTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)

                BusinessSectionTitle(title: BusinessStrings.answerOnBehalf(viewModel.business.displayName, team.members.count))
                    .businessRise(1)
                BusinessRowsCard {
                    ForEach(Array(team.members.enumerated()), id: \.element.id) { index, member in
                        if index > 0 { BusinessDivider() }
                        HStack(spacing: 12) {
                            BusinessInitials(name: team.displayName(of: member))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(team.displayName(of: member)).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                                Text("\(BusinessStrings.role(member.role)) · \(team.placeName(of: member))")
                                    .font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .frame(minHeight: 56)
                    }
                    BusinessDivider()
                    Button(action: onOpenTeam) {
                        HStack {
                            Text(BusinessStrings.manageInTeam).font(.system(size: 16, weight: .medium)).foregroundStyle(ChatColors.primary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
                .businessRise(1)
                BusinessNote(text: BusinessStrings.accessNote).businessRise(1)

                BusinessSectionTitle(title: BusinessStrings.myDevicesCount(viewModel.devices.count)).businessRise(2)
                BusinessRowsCard {
                    ForEach(Array(viewModel.devices.enumerated()), id: \.element.id) { index, device in
                        if index > 0 { BusinessDivider() }
                        HStack(spacing: 12) {
                            Image(systemName: (device.platform ?? "").lowercased().contains("pad") ? "ipad" : "iphone")
                                .font(.system(size: 20))
                                .foregroundStyle(ChatColors.primary)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(device.model ?? device.platform ?? device.id)
                                    .font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                                Text([device.appVersion, device.city, device.lastSeen].compactMap { $0 }.joined(separator: " · "))
                                    .font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText).lineLimit(1)
                            }
                            Spacer()
                            if device.isBlocked {
                                BusinessStatusPill(text: BusinessStrings.deviceBlocked, tint: AppColors.statusDanger)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .frame(minHeight: 56)
                    }
                }
                .businessRise(2)
                BusinessNote(text: BusinessStrings.devicesNote).businessRise(2)
            }
            .padding(.bottom, 40)
        }
        .businessPage()
        .overlay { if viewModel.isLoading && viewModel.devices.isEmpty && team.members.isEmpty { BusinessSkeletonPage(kind: .list(rows: 4)) } }
        .businessNavigationBar()
        .task {
            await team.load()
            await viewModel.load()
        }
        .refreshable {
            await team.load()
            await viewModel.load()
        }
        .businessToast($viewModel.notice)
        .tint(ChatColors.primary)
    }
}
