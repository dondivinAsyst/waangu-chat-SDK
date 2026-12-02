//
//  CheckoutView.swift
//  FeatureChat
//
//  « Ma commande » (design v5 · B5): one screen whose title and body change as the order moves.
//  Paiement: the lines, the accepted cap, Mobile Money or cash at pickup, « Créer la commande ».
//  Ma commande: the pickup code, the order's timeline, the final total.
//  Mobile Money continues in the Commerce/PHARE flow of the environment, which the contract does
//  not describe (question 5): here only the intent and its status are shown.
//

import SwiftUI
import WaanguSharedUI

struct CheckoutView: View {

    @StateObject private var viewModel: CheckoutViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var method: PaymentMethod = .mobileMoney

    init(viewModel: CheckoutViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    private var isPaymentStage: Bool { !viewModel.hasOrder }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header.businessRise(0)
                trackCard.businessRise(1)
                Group {
                    if isPaymentStage { paymentStage } else { orderStage }
                }
                .id(isPaymentStage)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 14)))
            }
            .padding(.bottom, 24)
            .animation(.businessEase(0.5), value: isPaymentStage)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if isPaymentStage { createBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .detail) } }
        .businessNavigationBar()
        .toolbar {
            if viewModel.hasOrder {
                ToolbarItem(placement: .primaryAction) {
                    Button { Task { await viewModel.refreshTracking() } } label: { Image(systemName: "arrow.clockwise") }
                        .accessibilityLabel(BusinessStrings.refreshTracking)
                }
            }
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.refreshTracking() }
        .onBusinessOrderEvent(requestId: viewModel.request.id) {
            Task { await viewModel.refreshTracking() }
        }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    // MARK: Header and track

    /// The title (28/600) changes with the stage.
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(BusinessStrings.checkoutTitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
            Text(isPaymentStage ? BusinessStrings.stagePayment : BusinessStrings.stageMyOrder)
                .font(.system(size: 28, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(ChatColors.primaryText)
                .id(isPaymentStage)
                .transition(.opacity.combined(with: .offset(y: 5)))
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 14)
    }

    private var trackCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            OrderJourneyTrack(
                labels: BusinessStrings.buyerJourney,
                current: viewModel.journeyStep,
                isWaiting: viewModel.isWaitingForBusiness)
            BusinessDivider().padding(.horizontal, 8).padding(.top, 14)
            Text(statusLine)
                .font(.system(size: 14))
                .lineSpacing(3)
                .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                .padding(.horizontal, 8)
                .padding(.top, 12)
                .id(statusLine)
                .transition(.opacity.combined(with: .offset(y: 5)))
        }
        .padding(.horizontal, 8)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.34), value: statusLine)
    }

    /// Commerce's payment state once there is one, otherwise the Chat request's.
    private var statusLine: String {
        if let payment = viewModel.tracking?.paymentStatus { return BusinessStrings.paymentStatusLabel(payment) }
        return BusinessStrings.status(viewModel.request.status)
    }

    // MARK: Paiement

    /// The lines, the « Plafond accepté » row (the cap the buyer types), then the two methods.
    private var paymentStage: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                ForEach(viewModel.request.lines) { line in
                    kv("\(line.title.isEmpty ? line.productRef : line.title) × \(line.quantity)", nil)
                    BusinessDivider()
                }
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(BusinessStrings.acceptedCap).font(.appSubheadline).foregroundStyle(ChatColors.primaryText)
                        Text(BusinessStrings.acceptedCapHint).font(.appCaption1).foregroundStyle(ChatColors.secondaryText)
                    }
                    Spacer(minLength: 8)
                    TextField("0", text: $viewModel.maxTotal)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: 110)
                    TextField(BusinessStrings.fieldCurrency, text: $viewModel.currency)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 44)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(ChatColors.primary.opacity(0.04))
            }
            .background(ChatColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.top, 12)

            VStack(spacing: 8) {
                methodCard(.mobileMoney, BusinessStrings.mobileMoneyLabel, BusinessStrings.mobileMoneyHint)
                methodCard(.cash, BusinessStrings.cashAtPickupLabel, BusinessStrings.cashAtPickupHint)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
    }

    /// `.opt`: white, radius 20, a 22 pt radio dot, the label (500) and its grey hint.
    private func methodCard(_ value: PaymentMethod, _ label: String, _ hint: String) -> some View {
        let isOn = method == value
        return Button { method = value } label: {
            HStack(spacing: 12) {
                Circle()
                    .strokeBorder(isOn ? ChatColors.primary : AppColors.chipBorder, lineWidth: isOn ? 7 : 2)
                    .frame(width: 22, height: 22)
                    .animation(.businessEase(0.28), value: isOn)
                VStack(alignment: .leading, spacing: 0) {
                    Text(label).font(.system(size: 16, weight: .medium)).foregroundStyle(ChatColors.primaryText)
                    Text(hint).font(.appFootnote).foregroundStyle(ChatColors.secondaryText)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous)
                .strokeBorder(isOn ? ChatColors.primary : Color.clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// White, top radius 26: « Total estimé » and « Créer la commande ».
    private var createBar: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(BusinessStrings.totalAmount)
                    .font(.appSubheadline)
                    .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                Spacer()
                if let total = viewModel.checkout?.total {
                    Text(PriceText.string(total)).font(.system(size: 22, weight: .semibold).monospacedDigit())
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 12)
            BusinessPrimaryButton(title: BusinessStrings.createOrder, icon: "checkmark", isWorking: viewModel.isWorking) {
                Task { await viewModel.placeOrder(paying: method) }
            }
            .disabled(!viewModel.canPlaceOrder)
            .opacity(viewModel.canPlaceOrder || viewModel.isWorking ? 1 : 0.5)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous)
                .fill(ChatColors.cardBackground)
                .shadow(color: .black.opacity(0.06), radius: 12, y: -8)
                .ignoresSafeArea()
        )
    }

    // MARK: Ma commande

    /// The code, the timeline, the final total.
    private var orderStage: some View {
        VStack(spacing: 12) {
            if let code = viewModel.tracking?.pickupCode, !code.isEmpty {
                VStack(spacing: 2) {
                    Text(BusinessStrings.pickupCodeFor(viewModel.tracking?.orderNumber ?? viewModel.checkout?.orderNumber ?? ""))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ChatColors.secondaryText)
                    Text(Self.spaced(code))
                        .font(.system(size: 42, weight: .semibold).monospacedDigit())
                        .tracking(8)
                        .foregroundStyle(ChatColors.primary)
                        .padding(.leading, 8)
                        .textSelection(.enabled)
                    Text(BusinessStrings.pickupCodeHint)
                        .font(.appFootnote)
                        .foregroundStyle(ChatColors.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 0) {
                step(BusinessStrings.orderCreated, detail: viewModel.tracking?.orderNumber ?? viewModel.checkout?.orderNumber,
                     done: true, last: false)
                step(viewModel.chosenMethod == .cash ? BusinessStrings.paymentLineCash : BusinessStrings.paymentLineMomo,
                     detail: viewModel.chosenMethod == .cash ? BusinessStrings.payAtPickup
                                                             : viewModel.tracking?.paymentStatus.map(BusinessStrings.paymentStatusLabel),
                     done: viewModel.chosenMethod != nil, last: false)
                step(BusinessStrings.readyForPickup, detail: viewModel.tracking?.readyForPickupAt,
                     done: viewModel.tracking?.readyForPickupAt != nil, last: false)
                step(BusinessStrings.pickedUp, detail: viewModel.tracking?.pickedUpAt,
                     done: viewModel.isPickedUp, last: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            if viewModel.canChoosePayment && viewModel.chosenMethod == nil {
                VStack(spacing: 8) {
                    methodCard(.mobileMoney, BusinessStrings.mobileMoneyLabel, BusinessStrings.mobileMoneyHint)
                    methodCard(.cash, BusinessStrings.cashAtPickupLabel, BusinessStrings.cashAtPickupHint)
                    BusinessPrimaryButton(title: BusinessStrings.choosePayment, icon: "checkmark", isWorking: viewModel.isWorking) {
                        Task { await viewModel.pay(method) }
                    }
                }
            }

            if let total = viewModel.tracking?.total ?? viewModel.checkout?.total {
                HStack {
                    Text(BusinessStrings.finalTotal)
                    Spacer()
                    Text(PriceText.string(total)).monospacedDigit()
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ChatColors.primaryText)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    /// `.st`: a 14 pt point (filled when done, ringed when not), a line to the next, the text.
    private func step(_ title: String, detail: String?, done: Bool, last: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Circle()
                    .fill(done ? ChatColors.primary : ChatColors.cardBackground)
                    .overlay(Circle().strokeBorder(done ? Color.clear : AppColors.chipBorder, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .padding(.top, 3)
                if !last {
                    Rectangle()
                        .fill(done ? ChatColors.primary : AppColors.chipBorder)
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 15, weight: done ? .medium : .regular))
                    .foregroundStyle(done ? ChatColors.primaryText : ChatColors.secondaryText)
                if let detail, !detail.isEmpty {
                    Text(detail).font(.appFootnote).foregroundStyle(ChatColors.secondaryText)
                }
            }
            .padding(.bottom, last ? 0 : 14)
        }
        .animation(.businessEase(0.28), value: done)
    }

    private func kv(_ title: String, _ value: String?) -> some View {
        HStack {
            Text(title).font(.appSubheadline).foregroundStyle(ChatColors.primaryText)
            Spacer()
            if let value { Text(value).font(.system(size: 15).monospacedDigit()).foregroundStyle(ChatColors.primaryText.opacity(0.8)) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    /// « 482913 » → « 482 913 ».
    private static func spaced(_ code: String) -> String {
        guard code.count == 6, code.allSatisfy(\.isNumber) else { return code }
        return "\(code.prefix(3)) \(code.suffix(3))"
    }
}
