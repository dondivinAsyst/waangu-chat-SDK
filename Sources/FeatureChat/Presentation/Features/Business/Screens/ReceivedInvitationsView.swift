//
//  ReceivedInvitationsView.swift
//  FeatureChat
//
//  The invitations this user received. Shows the business, the role and the place before
//  accepting (contract §2).
//

import SwiftUI
import WaanguSharedUI

struct ReceivedInvitationsView: View {

    @StateObject private var viewModel: ReceivedInvitationsViewModel

    init(viewModel: ReceivedInvitationsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        List {
            ForEach(viewModel.invitations) { invitation in
                VStack(alignment: .leading, spacing: 8) {
                    Text(invitation.businessName).font(.headline)
                    Text(BusinessStrings.invitedAs(BusinessStrings.role(invitation.role)))
                        .font(.subheadline).foregroundStyle(.secondary)
                    if let location = invitation.locationName, !location.isEmpty {
                        Text(BusinessStrings.invitedAt(location)).font(.subheadline).foregroundStyle(.secondary)
                    }
                    HStack {
                        Button(BusinessStrings.accept) { Task { await viewModel.accept(invitation) } }
                            .buttonStyle(.borderedProminent)
                        Button(BusinessStrings.decline) { Task { await viewModel.decline(invitation) } }
                            .buttonStyle(.bordered)
                    }
                    .disabled(viewModel.isWorking)
                }
                .padding(.vertical, 4)
            }
        }
        .overlay {
            if viewModel.isLoading {
                BusinessSkeletonPage(kind: .list(rows: 3), showsHeader: false)
            } else if viewModel.isEmpty {
                ContentUnavailableView(BusinessStrings.invitationsEmpty, systemImage: "envelope.open")
            }
        }
        .navigationTitle(BusinessStrings.invitationsTitle)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(viewModel.notice ?? "", isPresented: Binding(
            get: { viewModel.notice != nil }, set: { if !$0 { viewModel.dismissNotice() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissNotice() }
        }
        .tint(ChatColors.primary)
    }
}
