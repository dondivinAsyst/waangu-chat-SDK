//
//  BusinessContractPendingViews.swift
//  FeatureChat
//
//  Four screens of the design (v5) whose routes exist (BUSINESS-03, 05, 20, 21) but whose request
//  and response fields the contract leaves as `{}` / `data: null`: Vérification (M3a), Fiches
//  clients (S3), Assistant (S5) and Publications (S6). They follow the design and read only what
//  the app already knows; their writes stay disabled until the contract names the fields —
//  sending guessed field names would fail silently on the server.
//

import SwiftUI
import WaanguSharedUI

// MARK: - M3a · Vérification

struct VerificationView: View {
    let business: BusinessSummary

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: business.displayName, title: BusinessStrings.verificationTitle)
                    .padding(.bottom, -4)
                    .businessRise(0)
                if business.isVerified {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(ChatColors.primary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(BusinessStrings.badgeGranted).font(.system(size: 18, weight: .semibold)).foregroundStyle(ChatColors.primaryText)
                            Text(BusinessStrings.badgeGrantedDetail).font(.system(size: 14)).foregroundStyle(ChatColors.secondaryText)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(ChatColors.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .padding(.horizontal, 16)
                    .businessRise(1)
                } else {
                    Text(BusinessStrings.verificationIntro)
                        .font(.system(size: 15))
                        .lineSpacing(5)
                        .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .padding(.horizontal, 16)
                        .businessRise(1)
                }
                BusinessNote(text: BusinessStrings.verificationNote).businessRise(2)
                BusinessNote(text: BusinessStrings.verificationOwnerNote).businessRise(2)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if !business.isVerified {
                // BLOCKED: POST verification-request body (« references to his documents ») is `{}` in the contract.
                BusinessPrimaryButton(title: BusinessStrings.sendDocuments, icon: "doc.badge.plus") {}
                    .disabled(true)
                    .opacity(0.5)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
        .businessNavigationBar()
        .tint(ChatColors.primary)
    }
}

// MARK: - S3 · Fiches clients

struct CustomersView: View {
    let business: BusinessSummary
    @State private var query = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: business.displayName, title: BusinessStrings.customersTitle)
                    .padding(.bottom, -4)
                    .businessRise(0)
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .medium)).foregroundStyle(ChatColors.secondaryText)
                    TextField(BusinessStrings.searchCustomers, text: $query).font(.system(size: 16))
                }
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(ChatColors.cardBackground, in: Capsule())
                .padding(.horizontal, 16)
                .businessRise(1)
                // BLOCKED: GET /customers response fields are not in the contract (BUSINESS-05).
                BusinessRowsCard { BusinessEmptyText(text: BusinessStrings.noCustomerMatches) }
                    .padding(.top, 12)
                    .businessRise(2)
                BusinessNote(text: BusinessStrings.customersNote).businessRise(2)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            BusinessPrimaryButton(title: BusinessStrings.newCustomerFile, icon: "plus") {}
                .disabled(true)
                .opacity(0.5)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .businessNavigationBar()
        .tint(ChatColors.primary)
    }
}

// MARK: - S5 · Assistant

struct AssistantView: View {
    let business: BusinessSummary
    @State private var name = ""
    @State private var firstMessage = ""
    @State private var topics = ""
    @State private var offersTeam = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: business.displayName, title: BusinessStrings.assistantTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)
                BusinessSectionTitle(title: BusinessStrings.assistantPresentation).businessRise(1)
                VStack(alignment: .leading, spacing: 0) {
                    BusinessTextField(placeholder: BusinessStrings.nameLabel, text: $name)
                    BusinessFieldLabel(text: BusinessStrings.assistantFirstMessage)
                    BusinessTextField(placeholder: BusinessStrings.assistantFirstMessage, text: $firstMessage, multiline: true)
                    BusinessFieldLabel(text: BusinessStrings.assistantTopics)
                    BusinessTextField(placeholder: BusinessStrings.assistantTopics, text: $topics, multiline: true)
                }
                .padding(.horizontal, 16)
                .businessRise(1)
                BusinessSectionTitle(title: BusinessStrings.assistantHandoff).businessRise(2)
                BusinessRowsCard {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(BusinessStrings.assistantOfferTeam).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                            Text(BusinessStrings.assistantOfferTeamSub).font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
                        }
                        Spacer()
                        Toggle("", isOn: $offersTeam).labelsHidden().tint(ChatColors.primary)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                }
                .businessRise(2)
                BusinessNote(text: BusinessStrings.assistantHandoffNote).businessRise(2)
            }
            .padding(.bottom, 110)
        }
        // BLOCKED: GET/PUT business-assistant/{scope} fields are not in the contract (BUSINESS-20.1).
        .disabled(true)
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark") {}
                .disabled(true)
                .opacity(0.5)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .businessNavigationBar()
        .tint(ChatColors.primary)
    }
}

// MARK: - S6 · Publications

struct PostsView: View {
    let business: BusinessSummary
    @State private var tab = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: business.displayName, title: BusinessStrings.postsTitle)
                    .padding(.bottom, -4)
                    .businessRise(0)
                BusinessSegmented(options: [(0, BusinessStrings.statusesTab), (1, BusinessStrings.channelTab)], selection: $tab)
                    .businessRise(1)
                BusinessNote(text: tab == 0 ? BusinessStrings.statusNote(business.displayName) : BusinessStrings.channelNote)
                    .id(tab)
                    .transition(.opacity.combined(with: .offset(y: 12)))
                    .businessRise(2)
            }
            .padding(.bottom, 110)
            .animation(.businessEase(0.38), value: tab)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            // BLOCKED: posting a story or a channel message *as the business* has no field in
            // CreateStoryPayload / the channel routes for the business identity (BUSINESS-21).
            BusinessPrimaryButton(title: tab == 0 ? BusinessStrings.newStatus : BusinessStrings.newChannelPost, icon: "plus") {}
                .disabled(true)
                .opacity(0.5)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .businessNavigationBar()
        .tint(ChatColors.primary)
    }
}
