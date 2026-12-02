//
//  OrderRequestView.swift
//  FeatureChat
//
//  The buyer's request (design v5 · B3 « Votre demande »): the track, the lines with « − qty + »,
//  « + Ajouter un produit », the indicative-prices note, then the total, « Envoyer » and its
//  caption: the request is sent in the conversation with the shop, then can't be changed.
//  The Chat request state is shown alone: order, payment and delivery states are Commerce's.
//

import SwiftUI
import WaanguSharedUI

struct OrderRequestView: View {

    @StateObject private var viewModel: OrderRequestViewModel
    private let makeCatalogViewModel: () -> CatalogViewModel
    private let onOpenCheckout: (OrderRequest) -> Void
    @State private var showsPicker = false

    init(viewModel: OrderRequestViewModel, makeCatalogViewModel: @escaping () -> CatalogViewModel,
         onOpenCheckout: @escaping (OrderRequest) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.makeCatalogViewModel = makeCatalogViewModel
        self.onOpenCheckout = onOpenCheckout
    }

    var body: some View {
        content
            .disabled(viewModel.isWorking)
            .overlay { overlayContent }
            .businessNavigationBar()
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
            // The request shown is a cart until it is sent: only a sent one is read again on an event.
            .onBusinessOrderEvent(requestId: viewModel.request?.id ?? "") { reloadIfSent() }
            .sheet(isPresented: $showsPicker) { picker }
            .alert(BusinessStrings.errorTitle, isPresented: errorBinding) {
                Button(BusinessStrings.ok) { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .alert(viewModel.conflictNotice ?? "", isPresented: conflictBinding) {
                Button(BusinessStrings.ok) { viewModel.dismissConflict() }
            }
            .alert(viewModel.submittedNotice ?? "", isPresented: submittedBinding) {
                Button(BusinessStrings.ok) { viewModel.dismissSubmitted() }
            }
            .tint(ChatColors.primary)
    }

    private var content: some View {
        ScrollView {
            if let request = viewModel.request {
                VStack(alignment: .leading, spacing: 0) {
                    header.businessRise(0)
                    trackCard
                        .padding(.top, 16)
                        .padding(.bottom, 4)
                        .businessRise(1)
                    lines(request).businessRise(2)
                    if viewModel.canEdit {
                        Text(BusinessStrings.cartPricesNote)
                            .font(.appFootnote)
                            .foregroundStyle(ChatColors.secondaryText)
                            .padding(.top, 6)
                            .businessRise(3)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(ChatColors.cardBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if let request = viewModel.request { bottom(request) }
        }
    }

    // MARK: Header

    /// « Votre demande » (26/600) under its small grey line.
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(viewModel.canEdit ? BusinessStrings.cartTitle : BusinessStrings.requestTitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
            Text(BusinessStrings.yourRequest)
                .font(.system(size: 26, weight: .semibold))
                .tracking(-0.4)
                .foregroundStyle(ChatColors.primaryText)
        }
    }

    // MARK: Track

    /// The buyer's track in a pale card (radius 20, 14 pt inset), 8 pt wider than the content.
    private var trackCard: some View {
        OrderJourneyTrack(
            labels: BusinessStrings.buyerJourney,
            current: viewModel.journeyStep,
            isWaiting: viewModel.isWaitingForBusiness)
            .padding(.vertical, 14)
            .background(ChatColors.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
            .padding(.horizontal, -8)
    }

    // MARK: Lines

    /// `.line`: a 56 pt picture (radius 14), the name (16/600), the stepper; then « + Ajouter un
    /// produit » (44 pt) under a line.
    private func lines(_ request: OrderRequest) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(request.lines.enumerated()), id: \.element.id) { index, line in
                if index > 0 { BusinessDivider() }
                lineRow(line)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
            if viewModel.canEdit {
                BusinessDivider()
                Button { showsPicker = true } label: {
                    Text("+ \(BusinessStrings.addProduct)")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .animation(.businessEase(0.4), value: request.lines.map(\.id))
    }

    private func lineRow(_ line: OrderRequestLine) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "shippingbox")
                .foregroundStyle(ChatColors.primary)
                .frame(width: 56, height: 56)
                .background(ChatColors.primary.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            Text(line.title.isEmpty ? line.productRef : line.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ChatColors.primaryText)
                .lineLimit(1)
            Spacer(minLength: 8)
            if viewModel.canEdit {
                QuantityStepper(
                    quantity: line.quantity,
                    onChange: { value in Task { await viewModel.change(productRef: line.productRef, quantity: value) } })
            } else {
                Text("× \(line.quantity)").font(.appSubheadline).foregroundStyle(ChatColors.secondaryText).monospacedDigit()
            }
        }
        .padding(.vertical, 12)
    }

    // MARK: Bottom

    /// Draft: « Total indicatif · N articles », « Envoyer », and where it goes. Confirmed:
    /// « Passer la commande » (its buyer only: the server checks), hidden when the provider does
    /// not implement `checkout` (contract §7).
    @ViewBuilder
    private func bottom(_ request: OrderRequest) -> some View {
        if viewModel.canEdit {
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(BusinessStrings.indicativeTotal(viewModel.itemCount))
                        .font(.appSubheadline)
                        .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                        .contentTransition(.numericText(value: Double(viewModel.itemCount)))
                        .animation(.businessEase(0.34), value: viewModel.itemCount)
                    Spacer()
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 12)
                BusinessPrimaryButton(title: BusinessStrings.sendToBusiness, icon: "paperplane",
                                      isWorking: viewModel.isWorking) {
                    Task { await viewModel.submit() }
                }
                .disabled(!viewModel.canSubmit)
                .opacity(viewModel.canSubmit || viewModel.isWorking ? 1 : 0.5)
                Text(BusinessStrings.sentIsFinal)
                    .font(.appCaption1)
                    .foregroundStyle(ChatColors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 8)
            .background(ChatColors.cardBackground.ignoresSafeArea())
            .businessRise(4)
        } else if request.status == .confirmed && viewModel.canCheckout {
            BusinessPrimaryButton(title: BusinessStrings.placeOrder, icon: "creditcard") { onOpenCheckout(request) }
                .businessBottomBar()
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var overlayContent: some View {
        if viewModel.isLoading && viewModel.request == nil {
            BusinessSkeletonPage(kind: .detail)
        } else if let request = viewModel.request, request.lines.isEmpty {
            ContentUnavailableView(BusinessStrings.cartEmpty, systemImage: "cart",
                                   description: Text(BusinessStrings.cartEmptyDetail))
                .allowsHitTesting(false)
        }
    }

    private var picker: some View {
        NavigationStack {
            CartProductPickerView(viewModel: makeCatalogViewModel()) { product in
                Task { await viewModel.add(productRef: product.productRef) }
                showsPicker = false
            }
        }
    }

    private func reloadIfSent() {
        guard viewModel.request?.isDraft == false else { return }
        Task { await viewModel.load() }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
    }

    private var conflictBinding: Binding<Bool> {
        Binding(get: { viewModel.conflictNotice != nil }, set: { if !$0 { viewModel.dismissConflict() } })
    }

    private var submittedBinding: Binding<Bool> {
        Binding(get: { viewModel.submittedNotice != nil }, set: { if !$0 { viewModel.dismissSubmitted() } })
    }
}

/// `.stp`: « − qty + » in a pale capsule (36 pt). At 1, « − » becomes a bin that removes the line.
private struct QuantityStepper: View {
    let quantity: Int
    let onChange: (Int) -> Void

    private var atMinimum: Bool { quantity <= CartRules.quantityRange.lowerBound }

    var body: some View {
        HStack(spacing: 0) {
            button(atMinimum ? "trash" : "minus", label: atMinimum ? BusinessStrings.remove : BusinessStrings.decreaseQuantity) {
                onChange(atMinimum ? 0 : quantity - 1)
            }
            Text("\(quantity)")
                .font(.system(size: 15, weight: .semibold).monospacedDigit())
                .foregroundStyle(ChatColors.primary)
                .frame(minWidth: 16)
                .contentTransition(.numericText(value: Double(quantity)))
                .animation(.businessEase(0.34), value: quantity)
                .accessibilityLabel(BusinessStrings.quantityLabel(quantity))
            button("plus", label: BusinessStrings.increaseQuantity) { onChange(quantity + 1) }
                .disabled(quantity >= CartRules.quantityRange.upperBound)
        }
        .frame(height: 36)
        .background(Capsule().fill(ChatColors.primary.opacity(0.1)))
    }

    private func button(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ChatColors.primary)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Picks one product of the catalog to add to the cart.
private struct CartProductPickerView: View {

    @StateObject private var viewModel: CatalogViewModel
    let onPick: (CatalogProduct) -> Void

    init(viewModel: CatalogViewModel, onPick: @escaping (CatalogProduct) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onPick = onPick
    }

    var body: some View {
        List {
            ForEach(viewModel.products) { product in
                Button { onPick(product) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(product.title).font(.headline).lineLimit(2)
                            OfferSummary(offer: viewModel.offers[product.productRef],
                                         showsPrice: viewModel.showsPrices, showsStock: viewModel.showsStock)
                        }
                        Spacer()
                        Image(systemName: "plus.circle").foregroundStyle(ChatColors.primary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .task { await viewModel.loadMoreIfNeeded(current: product) }
            }
        }
        .overlay {
            if viewModel.isLoading && viewModel.products.isEmpty {
                BusinessSkeletonPage(kind: .list(), showsHeader: false)
            } else if viewModel.isEmpty {
                ContentUnavailableView(BusinessStrings.catalogEmpty, systemImage: "shippingbox")
            }
        }
        .navigationTitle(BusinessStrings.addProduct)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .tint(ChatColors.primary)
    }
}
