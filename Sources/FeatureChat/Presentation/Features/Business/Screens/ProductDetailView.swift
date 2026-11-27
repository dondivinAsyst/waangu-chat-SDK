//
//  ProductDetailView.swift
//  FeatureChat
//
//  One product (design v5 · R4): a 330 pt photo, then a panel with the name, the indicative
//  price and the description; the business card, the quantity, a note; « Écrire » and
//  « Ajouter à la demande ». The request is made in the conversation with the business, so both
//  open that conversation. Videos open outside the app.
//

import SwiftUI
import WaanguSharedUI

struct ProductDetailView: View {

    @StateObject private var viewModel: ProductDetailViewModel
    @Environment(\.openURL) private var openURL
    @State private var quantity = 1
    private let onOpenStorefront: (() -> Void)?
    private let onWrite: (() -> Void)?
    /// Adds this product, with the chosen quantity, to the cart of the latest card the shop shared.
    private let onAddToRequest: ((Int) -> Void)?

    init(viewModel: ProductDetailViewModel, onOpenStorefront: (() -> Void)? = nil, onWrite: (() -> Void)? = nil,
         onAddToRequest: ((Int) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpenStorefront = onOpenStorefront
        self.onWrite = onWrite
        self.onAddToRequest = onAddToRequest
    }

    var body: some View {
        let product = viewModel.product
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                photo(product)
                panel(product)
                    .padding(.top, -26)
                    .businessRise(0)
                businessCard
                    .padding(.top, 16)
                    .businessRise(1)
                quantityCard
                    .padding(.top, 12)
                    .businessRise(2)
                BusinessNote(text: BusinessStrings.productNote).businessRise(2)
                videos(product)
            }
            .padding(.bottom, 120)
        }
        .ignoresSafeArea(edges: .top)
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            if let onWrite {
                BusinessFadedBottomBar {
                    GeometryReader { proxy in
                        let unit = (proxy.size.width - 10) / 2.6
                        HStack(spacing: 10) {
                            BusinessSecondaryButton(title: BusinessStrings.writeShort, icon: "bubble.left", action: onWrite)
                                .frame(width: unit)
                            BusinessPrimaryButton(title: BusinessStrings.addToRequest, icon: "plus") {
                                if let onAddToRequest { onAddToRequest(quantity) } else { onWrite() }
                            }
                                .shadow(color: ChatColors.primary.opacity(0.28), radius: 8, y: 6)
                                .frame(width: unit * 1.6)
                        }
                    }
                    .frame(height: 52)
                }
            }
        }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }

    // MARK: Photo and panel

    private func photo(_ product: CatalogProduct) -> some View {
        Group {
            if let url = imageURLs(product).first {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { ChatColors.primary.opacity(0.14) }
            } else {
                ZStack {
                    ChatColors.primary.opacity(0.14)
                    Image(systemName: "shippingbox").font(.system(size: 44)).foregroundStyle(ChatColors.primary)
                }
            }
        }
        .frame(height: 330)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }

    /// Grey panel, top radius 26: the name (26/600), the price (22/600, primary) with « prix
    /// indicatif », the description (15, line height 1.5).
    private func panel(_ product: CatalogProduct) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(product.title)
                .font(.system(size: 26, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(ChatColors.primaryText)
            if let price = viewModel.offer?.displayedPrice ?? product.referencePrice {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(PriceText.string(price))
                        .font(.system(size: 22, weight: .semibold).monospacedDigit())
                        .foregroundStyle(ChatColors.primary)
                    Text(BusinessStrings.indicativePrice)
                        .font(.system(size: 13))
                        .foregroundStyle(ChatColors.secondaryText)
                }
                .padding(.top, 4)
            } else if viewModel.isLoading {
                SkeletonView(width: 140, height: 22)
                    .padding(.top, 6)
            }
            if let description = product.description, !description.isEmpty {
                BusinessExpandableText(text: description, lineLimit: 5, lineSpacing: 5)
                    .padding(.top, 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous)
                .fill(Color(.systemGroupedBackground))
        )
    }

    // MARK: Cards

    /// The business and where to pick up; opens the storefront.
    private var businessCard: some View {
        Button { onOpenStorefront?() } label: {
            HStack(spacing: 12) {
                BusinessInitials(name: viewModel.business.displayName, size: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(viewModel.business.displayName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ChatColors.primaryText)
                    Text(BusinessStrings.pickupAt(viewModel.location.name))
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
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(onOpenStorefront == nil)
        .padding(.horizontal, 16)
    }

    /// « Quantité » and the pale « − n + » (36 pt buttons in a 22 pt-radius capsule).
    private var quantityCard: some View {
        HStack {
            Text(BusinessStrings.quantity).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
            Spacer()
            HStack(spacing: 4) {
                stepperButton("minus", label: BusinessStrings.decreaseQuantity) {
                    quantity = max(CartRules.quantityRange.lowerBound, quantity - 1)
                }
                Text("\(quantity)")
                    .font(.system(size: 16, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ChatColors.primary)
                    .frame(minWidth: 28)
                    .contentTransition(.numericText(value: Double(quantity)))
                    .animation(.businessEase(0.34), value: quantity)
                stepperButton("plus", label: BusinessStrings.increaseQuantity) {
                    quantity = min(CartRules.quantityRange.upperBound, quantity + 1)
                }
            }
            .padding(4)
            .background(Capsule().fill(ChatColors.primary.opacity(0.1)))
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
    }

    private func stepperButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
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

    @ViewBuilder
    private func videos(_ product: CatalogProduct) -> some View {
        let urls = product.media.filter { $0.kind == .video }.compactMap { URL(string: $0.url) }
        if !urls.isEmpty {
            BusinessSectionTitle(title: BusinessStrings.videos)
            BusinessRowsCard {
                ForEach(Array(urls.enumerated()), id: \.element) { index, url in
                    if index > 0 { BusinessDivider() }
                    BusinessRowButton(icon: "play.rectangle", title: url.lastPathComponent) { openURL(url) }
                }
            }
        }
    }

    private func imageURLs(_ product: CatalogProduct) -> [URL] {
        var urls: [String] = []
        if let main = product.imageURL { urls.append(main) }
        urls += product.media.filter { $0.kind == .image }.map(\.url)
        return urls.compactMap(URL.init(string:))
    }
}
