//
//  MerchantOrderView.swift
//  FeatureChat
//
//  A request received in a conversation (design v5 · M7): the track (Reçue · Confirmée · Payée ·
//  Retirée) with its status pill and hint, the lines, the link to every order of the
//  conversation, and the decision bar: Refuser / Confirmer, a confirm step before refusing,
//  then « Retour à la discussion ». The buyer's pickup code never appears here.
//

import SwiftUI
import WaanguSharedUI

struct MerchantOrderView: View {

    @StateObject private var viewModel: MerchantOrderViewModel
    @Environment(\.dismiss) private var dismiss
    private let onOpenOrders: ((OrderRequestScope) -> Void)?

    /// The second step of « Refuser »: Garder / Refuser la demande.
    @State private var confirmsRefusal = false

    init(viewModel: MerchantOrderViewModel, onOpenOrders: ((OrderRequestScope) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpenOrders = onOpenOrders
    }

    var body: some View {
        ScrollView {
            if let request = viewModel.request {
                VStack(alignment: .leading, spacing: 0) {
                    header(request).businessRise(0)
                    trackCard.businessRise(1)
                    linesCard(request).padding(.top, 12).businessRise(2)
                    Text(BusinessStrings.pickupCodeNeverShown)
                        .font(.system(size: 13))
                        .foregroundStyle(ChatColors.secondaryText)
                        .padding(.horizontal, 32)
                        .padding(.top, 10)
                        .businessRise(3)
                    if let scope = viewModel.ordersScope, let onOpenOrders {
                        Button { onOpenOrders(scope) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "list.bullet.rectangle")
                                Text(BusinessStrings.allOrdersInConversation)
                                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                            }
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(ChatColors.primary)
                            .frame(height: 32)
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .padding(.horizontal, 32)
                        .padding(.top, 12)
                        .businessRise(3)
                    }
                }
                .padding(.bottom, 24)
            }
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if viewModel.request != nil { decisionBar.businessRise(4) }
        }
        .overlay { if viewModel.isLoading && viewModel.request == nil { BusinessSkeletonPage(kind: .detail) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .onBusinessOrderEvent(requestId: viewModel.requestId) { Task { await viewModel.load() } }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(viewModel.conflictNotice ?? "", isPresented: Binding(
            get: { viewModel.conflictNotice != nil }, set: { if !$0 { viewModel.dismissConflict() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissConflict() }
        }
        .tint(ChatColors.primary)
    }

    // MARK: Header

    /// A 52 pt round mark, « place · time » (13/500), then the title (28/600).
    private func header(_ request: OrderRequest) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "person.fill")
                .font(.system(size: 20))
                .foregroundStyle(ChatColors.primary)
                .frame(width: 52, height: 52)
                .background(Circle().fill(ChatColors.primary.opacity(0.12)))
                .overlay(Circle().strokeBorder(ChatColors.cardBackground, lineWidth: 3))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                if let time = Self.time(request.updatedAt) {
                    Text(time)
                        .font(.system(size: 13, weight: .medium).monospacedDigit())
                        .foregroundStyle(ChatColors.secondaryText)
                }
                Text(BusinessStrings.merchantOrderTitle)
                    .font(.system(size: 28, weight: .semibold))
                    .tracking(-0.5)
                    .foregroundStyle(ChatColors.primaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 14)
    }

    // MARK: Track

    /// The track, a line, then the status pill and the hint (the pair changes with a 5 pt rise).
    private var trackCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            OrderJourneyTrack(
                labels: BusinessStrings.merchantJourney,
                current: viewModel.isRefused ? 0 : viewModel.journeyStep,
                isWaiting: viewModel.isWaitingForBuyer)
            BusinessDivider()
                .padding(.horizontal, 8)
                .padding(.top, 14)
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle().fill(pillTint).frame(width: 8, height: 8)
                    Text(confirmsRefusal ? BusinessStrings.toDo : viewModel.statusBadge)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(pillTint)
                }
                .fixedSize()
                Text(confirmsRefusal ? BusinessStrings.hintRefuseConfirm : viewModel.statusHint)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.primaryText.opacity(0.8))
            }
            .padding(.horizontal, 8)
            .padding(.top, 12)
            .id("\(viewModel.statusBadge)\(confirmsRefusal)")
            .transition(.opacity.combined(with: .offset(y: 5)))
        }
        .padding(.horizontal, 8)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.34), value: viewModel.statusBadge)
        .animation(.businessEase(0.34), value: confirmsRefusal)
    }

    private var pillTint: Color {
        viewModel.journeyStep == 0 && !viewModel.isRefused ? AppColors.statusWarning : ChatColors.primary
    }

    // MARK: Lines

    /// `.line`: a 48 pt picture, the name (16/600), « Quantité : n ».
    private func linesCard(_ request: OrderRequest) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(request.lines.enumerated()), id: \.element.id) { index, line in
                if index > 0 { BusinessDivider() }
                HStack(spacing: 12) {
                    Image(systemName: "shippingbox")
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 48, height: 48)
                        .background(ChatColors.primary.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(line.title.isEmpty ? line.productRef : line.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(ChatColors.primaryText)
                            .lineLimit(2)
                        Text(BusinessStrings.quantityLabel(line.quantity))
                            .font(.system(size: 14).monospacedDigit())
                            .foregroundStyle(ChatColors.secondaryText)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
    }

    // MARK: Decision bar

    /// White, top radius 26. Three layers swap (fade + 12 pt, 0.42 s): the decision, the refusal
    /// check, and « Retour à la discussion » once decided.
    private var decisionBar: some View {
        ZStack {
            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.cancelRequest, icon: "xmark",
                                                   tint: AppColors.statusDanger) { confirmsRefusal = true },
                primary: BusinessPrimaryButton(title: BusinessStrings.confirmRequest, icon: "checkmark",
                                               isWorking: viewModel.isWorking && !confirmsRefusal) {
                    Task { await viewModel.decide(.confirmed) }
                })
                .barLayer(visible: viewModel.showsDecision && !confirmsRefusal)

            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.keep) { confirmsRefusal = false },
                primary: BusinessPrimaryButton(title: BusinessStrings.refuseRequest, icon: "xmark",
                                               isWorking: viewModel.isWorking) {
                    Task {
                        await viewModel.decide(.cancelled)
                        confirmsRefusal = false
                    }
                })
                .tint(AppColors.statusDanger)
                .barLayer(visible: viewModel.showsDecision && confirmsRefusal)

            BusinessSecondaryButton(title: BusinessStrings.backToConversation, icon: "bubble.left") { dismiss() }
                .barLayer(visible: !viewModel.showsDecision)
        }
        .frame(height: 52)
        .disabled(viewModel.isWorking)
        .animation(.businessEase(0.42), value: viewModel.showsDecision)
        .animation(.businessEase(0.42), value: confirmsRefusal)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous)
                .fill(ChatColors.cardBackground)
                .shadow(color: .black.opacity(0.06), radius: 12, y: -8)
                .ignoresSafeArea()
        )
    }

    private static func time(_ iso: String?) -> String? {
        guard let iso, let date = ISO8601DateFormatter().date(from: iso) else { return nil }
        return date.formatted(date: .omitted, time: .shortened)
    }
}

private extension View {
    func barLayer(visible: Bool) -> some View {
        opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 12)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}
