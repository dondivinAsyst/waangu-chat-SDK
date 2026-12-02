//
//  ChannelInviteLinkSheet.swift
//  FeatureChat
//
//  Sheet for channel owners to manage their channel invite link
//  (generate, view, share, revoke)
//

import SwiftUI
import WaanguSharedUI

struct ChannelInviteLinkSheet: View {
    
    @StateObject var viewModel: ChannelInviteLinkViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            if let link = viewModel.inviteLink, viewModel.hasActiveLink {
                                activeLinkSection(link)
                            } else if viewModel.inviteLink != nil {
                                inactiveLinkSection()
                            } else {
                                noLinkSection()
                            }
                            
                            if let errorMessage = viewModel.errorMessage {
                                errorSection(errorMessage)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle(viewModel.t(ChatTranslationKeys.CHANNELS_INVITE_LINK))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.t(ChatTranslationKeys.GROUP_INFO_CLOSE)) {
                        dismiss()
                    }
                }
            }
            .onAppear {
                viewModel.loadInviteLink()
            }
            .sheet(isPresented: $viewModel.showShareSheet) {
                if let link = viewModel.inviteLink {
                    ShareSheet(items: [link.inviteUrl])
                }
            }
            .confirmationDialog(
                viewModel.t(ChatTranslationKeys.CHANNELS_LINK_REVOKE_TITLE),
                isPresented: $viewModel.showRevokeConfirmation,
                titleVisibility: .visible
            ) {
                Button(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_REVOKE), role: .destructive) {
                    viewModel.revokeInviteLink()
                }
                Button(viewModel.common("cancel"), role: .cancel) {}
            } message: {
                Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_REVOKE_MESSAGE))
            }
        }
    }
    
    // MARK: - Active Link Section
    
    private func activeLinkSection(_ link: ChannelInviteLink) -> some View {
        VStack(spacing: 16) {
            // Status Badge
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(ChatColors.primary)
                Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_STATUS_ACTIVE))
                    .font(.headline)
                    .foregroundColor(ChatColors.primary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(ChatColors.primary.opacity(0.1))
            .cornerRadius(AppCornerRadius.md)
            
            // Link URL Display
            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.t(ChatTranslationKeys.CHANNELS_INVITE_LINK))
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Text(link.inviteUrl)
                        .font(.system(.body, design: .monospaced))
                        .lineLimit(2)
                        .truncationMode(.middle)
                    
                    Spacer()
                    
                    Button {
                        viewModel.copyInviteLinkToClipboard()
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .foregroundColor(ChatColors.primary)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(AppCornerRadius.md)
            
            // Link Stats
            VStack(alignment: .leading, spacing: 12) {
                if let usageText = viewModel.linkUsageText {
                    statsRow(icon: "person.2.fill", text: usageText)
                }
                
                if let expirationText = viewModel.linkExpirationText {
                    statsRow(icon: "clock.fill", text: expirationText)
                }
                
                statsRow(
                    icon: "calendar",
                    text: "\(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_CREATED)) \(formattedDate(link.createdAt))"
                )
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(AppCornerRadius.md)
            
            // Actions
            VStack(spacing: 12) {
                Button {
                    viewModel.shareInviteLink()
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_SHARE))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(ChatColors.primary)
                    .foregroundColor(.white)
                    .cornerRadius(AppCornerRadius.md)
                }
                
                Button {
                    viewModel.regenerateInviteLink()
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_REGENERATE))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.systemGray5))
                    .foregroundColor(.primary)
                    .cornerRadius(AppCornerRadius.md)
                }
                
                Button {
                    viewModel.confirmRevoke()
                } label: {
                    HStack {
                        Image(systemName: "xmark.circle")
                        Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_REVOKE))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.systemGray5))
                    .foregroundColor(.red)
                    .cornerRadius(AppCornerRadius.md)
                }
            }
        }
    }
    
    // MARK: - Inactive Link Section
    
    private func inactiveLinkSection() -> some View {
        VStack(spacing: 16) {
            Image(systemName: "link.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_STATUS_INACTIVE))
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_INACTIVE_DESC))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button {
                viewModel.generateInviteLink()
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_GENERATE))
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(ChatColors.primary)
                .foregroundColor(.white)
                .cornerRadius(AppCornerRadius.md)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 40)
    }
    
    // MARK: - No Link Section
    
    private func noLinkSection() -> some View {
        VStack(spacing: 16) {
            Image(systemName: "link.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(ChatColors.primary)
            
            Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_NO_ACTIVE))
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_ONBOARDING_SUBTITLE))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            VStack(alignment: .leading, spacing: 12) {
                featureRow(icon: "link", text: viewModel.t(ChatTranslationKeys.CHANNELS_LINK_FEATURE_SHAREABLE))
                featureRow(icon: "square.and.arrow.up", text: viewModel.t(ChatTranslationKeys.CHANNELS_LINK_FEATURE_SHAREABLE_DESC))
                featureRow(icon: "person.badge.plus", text: viewModel.t(ChatTranslationKeys.CHANNELS_LINK_FEATURE_DISCOVERY))
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(AppCornerRadius.md)
            .padding(.horizontal)
            
            Button {
                viewModel.generateInviteLink()
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text(viewModel.t(ChatTranslationKeys.CHANNELS_LINK_GENERATE))
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(ChatColors.primary)
                .foregroundColor(.white)
                .cornerRadius(AppCornerRadius.md)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 40)
    }
    
    // MARK: - Error Section
    
    private func errorSection(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(AppCornerRadius.md)
    }
    
    // MARK: - Helper Views
    
    private func statsRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(ChatColors.primary)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
            Spacer()
        }
    }
    
    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(ChatColors.primary)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
