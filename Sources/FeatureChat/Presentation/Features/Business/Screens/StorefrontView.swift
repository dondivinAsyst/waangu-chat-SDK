//
//  StorefrontView.swift
//  FeatureChat
//
//  What a buyer sees of a business (design v5 · B2 Vitrine): cover, logo, name, the round
//  contact buttons, the products of the first place with « + », the places, and a bottom bar
//  that turns into « Voir la demande » once something is picked. The request itself is made in
//  the conversation with the business, so « Voir la demande » opens that conversation.
//

import SwiftUI
import WaanguSharedUI

struct StorefrontView: View {

    @StateObject private var viewModel: StorefrontViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @State private var heroSettled = false
    /// The place whose sheet is open.
    @State private var openedLocation: BusinessLocation?
    /// What the buyer picked with « + », by product reference. A draft on screen only.
    @State private var quantities: [String: Int] = [:]
    @State private var prices: [String: CatalogPrice] = [:]

    private let onOpenLocation: (BusinessLocation) -> Void
    private let onOpenConversation: ((ConversationType) -> Void)?
    private let makeCatalogViewModel: ((BusinessLocation) -> CatalogViewModel)?
    private let onOpenProduct: ((BusinessLocation, CatalogProduct, String) -> Void)?
    /// The request screen of a cart: conversation, shared card, storefront.
    private let onOpenRequest: ((String, String, SharedStorefrontRef) -> Void)?
    @State private var toast: String?

    init(viewModel: StorefrontViewModel, onOpenLocation: @escaping (BusinessLocation) -> Void,
         onOpenConversation: ((ConversationType) -> Void)? = nil,
         makeCatalogViewModel: ((BusinessLocation) -> CatalogViewModel)? = nil,
         onOpenProduct: ((BusinessLocation, CatalogProduct, String) -> Void)? = nil,
         onOpenRequest: ((String, String, SharedStorefrontRef) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpenRequest = onOpenRequest
        self.onOpenLocation = onOpenLocation
        self.onOpenConversation = onOpenConversation
        self.makeCatalogViewModel = makeCatalogViewModel
        self.onOpenProduct = onOpenProduct
    }

    @Environment(\.dismiss) private var dismiss

    private var canWrite: Bool { onOpenConversation != nil && viewModel.canWriteToBusiness }
    private var pickedCount: Int { quantities.values.reduce(0, +) }
    /// R6 · the owner paused the business: no storefront, no new requests.
    private var isPaused: Bool { viewModel.storefront?.business.isPaused == true }

    var body: some View {
        ScrollView {
            if let storefront = viewModel.storefront {
                VStack(spacing: 0) {
                    hero(storefront.business, height: isPaused ? 250 : 220)
                    if isPaused {
                        pausedPanel(storefront.business)
                            .padding(.top, -26)
                    } else {
                        panel(storefront)
                            .padding(.top, -32)
                            .businessRise(0)
                    }
                }
                .padding(.bottom, isPaused ? 120 : 24)
            }
        }
        .background((isPaused ? Color(.systemGroupedBackground) : ChatColors.cardBackground).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom) {
            if isPaused {
                BusinessFadedBottomBar {
                    BusinessSecondaryButton(title: BusinessStrings.backToDirectory, icon: "chevron.left") { dismiss() }
                }
            } else if viewModel.storefront != nil, canWrite {
                bottomBar.businessRise(4)
            }
        }
        .overlay {
            if viewModel.isLoading {
                BusinessSkeletonPage(kind: .grid())
            } else if let message = viewModel.errorMessage, viewModel.storefront == nil {
                VStack(spacing: 12) {
                    Text(message).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button(BusinessStrings.retry) { Task { await viewModel.load() } }
                }
                .padding()
            }
        }
        .businessNavigationBar()
        .sheet(item: $openedLocation) { location in
            LocationSheet(location: location, phone: viewModel.storefront?.business.phone,
                          onCall: call, onDirections: directions)
                .presentationDetents([.height(330)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .businessToast($toast)
        .tint(ChatColors.primary)
    }

    // MARK: Hero

    // MARK: Paused (R6)

    /// The logo and name, « En pause », what it means, then « En attendant »: the conversation
    /// with the shop (messages and orders stay reachable).
    private func pausedPanel(_ business: BusinessProfile) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                logo(business).padding(.top, -34)
                Text(business.displayName.isEmpty ? viewModel.business.displayName : business.displayName)
                    .font(.system(size: 24, weight: .semibold))
                    .tracking(-0.4)
                    .foregroundStyle(ChatColors.primaryText)
                    .padding(.top, 10)
                HStack(spacing: 6) {
                    Circle().fill(AppColors.statusWarning).frame(width: 8, height: 8)
                    Text(BusinessStrings.pausedBadge)
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.statusWarning)
                .padding(.top, 6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous)
                    .fill(Color(.systemGroupedBackground))
            )
            .businessRise(0)

            Text(BusinessStrings.storeClosedDetail)
                .font(.appSubheadline)
                .lineSpacing(5)
                .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .businessRise(1)

            if canWrite {
                BusinessSectionTitle(title: BusinessStrings.meanwhile).businessRise(2)
                BusinessRowsCard {
                    BusinessRowButton(title: BusinessStrings.yourConversationWithShop,
                                      subtitle: BusinessStrings.yourConversationWithShopDetail) { startConversation() }
                }
                .businessRise(2)
            }
        }
    }

    /// The cover (220 pt, 250 when paused); it settles from 1.06 when the page opens (0.7 s).
    private func hero(_ business: BusinessProfile, height: CGFloat) -> some View {
        Group {
            if let url = business.coverURL.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { ChatColors.primary.opacity(0.14) }
            } else {
                ChatColors.primary.opacity(0.14)
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .scaleEffect(heroSettled || reduceMotion ? 1 : 1.06)
        .clipped()
        .accessibilityHidden(true)
        .onAppear { withAnimation(.businessEase(0.7)) { heroSettled = true } }
    }

    // MARK: Panel

    /// White panel, top radius 28, overlapping the cover by 32 pt; 16 pt side padding.
    private func panel(_ storefront: StorefrontProfile) -> some View {
        let business = storefront.business
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                logo(business)
                placeLine(storefront.locations.first)
                    .padding(.bottom, 2)
            }
            .padding(.top, -30)
            HStack(spacing: 6) {
                Text(business.displayName.isEmpty ? viewModel.business.displayName : business.displayName)
                    .font(.system(size: 24, weight: .semibold))
                    .tracking(-0.4)
                    .foregroundStyle(ChatColors.primaryText)
                if business.isVerified {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(ChatColors.primary)
                        .accessibilityLabel(BusinessStrings.verified)
                }
            }
            .padding(.top, 10)
            if let description = business.description, !description.isEmpty {
                BusinessExpandableText(text: description)
                    .padding(.top, 4)
            }
            actions(business)
                .padding(.top, 14)
                .businessRise(1)
            if let first = storefront.locations.first, let makeCatalogViewModel {
                StorefrontProducts(
                    viewModel: makeCatalogViewModel(first),
                    quantities: $quantities,
                    prices: $prices,
                    onOpenProduct: { product, code in onOpenProduct?(first, product, code) })
                    .businessRise(2)
            }
            places(storefront.locations)
                .businessRise(3)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(ChatColors.cardBackground)
        )
    }

    /// 68 pt, radius 20, white 4 pt ring and a soft shadow.
    private func logo(_ business: BusinessProfile) -> some View {
        let placeholder = Image(systemName: "storefront")
            .font(.system(size: 26, weight: .medium))
            .foregroundStyle(ChatColors.primary)
            .frame(width: 68, height: 68)
            .background(ChatColors.primary.opacity(0.14))
        return Group {
            if let url = business.logoURL.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 68, height: 68)
        .clipShape(RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous).strokeBorder(ChatColors.cardBackground, lineWidth: 4))
        .shadow(color: .black.opacity(0.08), radius: 7, y: 4)
        .accessibilityHidden(true)
    }

    /// « 📍 Bujumbura · Ouvert maintenant », from the first place.
    @ViewBuilder
    private func placeLine(_ location: BusinessLocation?) -> some View {
        if let location, location.city?.isEmpty == false || location.hours?.status != nil {
            HStack(spacing: 6) {
                Image(systemName: "mappin")
                    .font(.system(size: 12, weight: .medium))
                if let city = location.city, !city.isEmpty {
                    Text(location.hours?.status == nil ? city : "\(city) ·")
                }
                if let status = location.hours?.status {
                    Text(BusinessStrings.hoursStatus(status))
                        .fontWeight(.medium)
                        .foregroundStyle(ChatColors.primary)
                }
            }
            .font(.system(size: 13))
            .foregroundStyle(ChatColors.secondaryText)
        }
    }

    // MARK: Contact buttons

    /// Écrire, Appeler, E-mail, Site web, Chaîne: 44 pt circles, 12/500 labels. A way the business
    /// did not fill in stays visible but dimmed, as in the design's row of five.
    private func actions(_ business: BusinessProfile) -> some View {
        let phone = business.phone.flatMap { URL(string: "tel:\($0.filter { !$0.isWhitespace })") }
        let mail = business.email.flatMap { URL(string: "mailto:\($0)") }
        let web = business.websiteURL.flatMap(URL.init(string:))
        return HStack(alignment: .top, spacing: 0) {
            action(BusinessStrings.writeShort, icon: "bubble.left", enabled: canWrite) { startConversation() }
            action(BusinessStrings.call, icon: "phone", enabled: phone != nil) { phone.map { openURL($0) } }
            action(BusinessStrings.email, icon: "envelope", enabled: mail != nil) { mail.map { openURL($0) } }
            action(BusinessStrings.website, icon: "globe", enabled: web != nil) { web.map { openURL($0) } }
            // The storefront read gives no channel to open yet.
            action(BusinessStrings.channelShort, icon: "megaphone", enabled: false) {}
        }
    }

    private func action(_ title: String, icon: String, enabled: Bool, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(ChatColors.primary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(ChatColors.primary.opacity(0.06)))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    // MARK: Places

    private func places(_ locations: [BusinessLocation]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            sectionTitle(BusinessStrings.places)
                .padding(.top, 14)
            if locations.isEmpty {
                Text(BusinessStrings.noPlaces)
                    .font(.system(size: 14))
                    .foregroundStyle(ChatColors.secondaryText)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 10)
            }
            ForEach(Array(locations.enumerated()), id: \.element.id) { index, location in
                if index > 0 { Rectangle().fill(ChatColors.separator.opacity(0.5)).frame(height: 1) }
                Button { openedLocation = location } label: { placeRow(location) }
                    .buttonStyle(ScaleButtonStyle())
            }
        }
    }

    private func placeRow(_ location: BusinessLocation) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(location.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                HStack(spacing: 0) {
                    if !location.addressLine.isEmpty {
                        Text(location.hours?.status == nil ? location.addressLine : "\(location.addressLine) · ")
                    }
                    if let status = location.hours?.status {
                        Text(BusinessStrings.hoursStatus(status))
                            .fontWeight(status.uppercased() == "OPEN" ? .medium : .regular)
                            .foregroundStyle(status.uppercased() == "OPEN" ? ChatColors.primary : ChatColors.secondaryText)
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(ChatColors.secondaryText)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func sectionTitle(_ title: String, trailing: String? = nil) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let trailing { Text(trailing) }
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(ChatColors.secondaryText)
        .padding(.horizontal, 4)
        .padding(.bottom, 2)
    }

    // MARK: Bottom bar

    /// « Écrire à cette entreprise », replaced by « Voir la demande · total · count » once a
    /// product is picked (layers swap: fade + 12 pt).
    private var bottomBar: some View {
        ZStack {
            barButton {
                HStack(spacing: 8) {
                    if viewModel.isStartingConversation {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "bubble.left")
                    }
                    Text(BusinessStrings.writeToBusiness)
                }
                .font(.system(size: 17, weight: .semibold))
                .frame(maxWidth: .infinity)
            }
            .layer(visible: pickedCount == 0)

            barButton {
                HStack(spacing: 10) {
                    Text(BusinessStrings.seeRequest)
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let total = pickedTotal {
                        Text(total)
                            .font(.system(size: 16, weight: .medium).monospacedDigit())
                            .foregroundStyle(Color.white.opacity(0.85))
                            .contentTransition(.numericText())
                    }
                    Text("\(pickedCount)")
                        .font(.system(size: 15, weight: .semibold).monospacedDigit())
                        .foregroundStyle(ChatColors.primary)
                        .contentTransition(.numericText(value: Double(pickedCount)))
                        .frame(minWidth: 36, minHeight: 36)
                        .background(Circle().fill(Color.white))
                }
                .padding(.leading, 12)
                .padding(.trailing, -12)
            }
            .layer(visible: pickedCount > 0)
        }
        .frame(height: 52)
        .animation(.businessEase(0.42), value: pickedCount > 0)
        .animation(.businessEase(0.34), value: pickedCount)
        .disabled(viewModel.isStartingConversation)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(ChatColors.cardBackground.opacity(0.94))
        .overlay(alignment: .top) { ChatColors.separator.opacity(0.5).frame(height: 1) }
    }

    private func barButton<Label: View>(@ViewBuilder label: () -> Label) -> some View {
        Button { pickedCount > 0 ? sendPicks() : startConversation() } label: {
            label()
                .foregroundStyle(Color.white)
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Capsule().fill(ChatColors.primary))
        }
        .buttonStyle(ScaleButtonStyle())
    }

    /// The sum of the picked lines at their shown price, when every line has one in one currency.
    private var pickedTotal: String? {
        let picked = quantities.filter { $0.value > 0 }
        let lines = picked.compactMap { ref, qty in prices[ref].map { ($0, qty) } }
        guard lines.count == picked.count, let currency = lines.first?.0.currency,
              lines.allSatisfy({ $0.0.currency == currency }) else { return nil }
        let amount = lines.reduce(Decimal(0)) { $0 + $1.0.amount * Decimal($1.1) }
        return PriceText.string(CatalogPrice(amount: amount, currency: currency))
    }

    // MARK: Actions

    /// The picks become the cart of the latest card the shop shared; without one, the
    /// conversation opens and says why.
    private func sendPicks() {
        let lines = quantities.filter { $0.value > 0 }.map { CartLineInput(productRef: $0.key, quantity: $0.value) }
        Task {
            switch await viewModel.sendPicks(lines, location: viewModel.storefront?.locations.first) {
            case .request(let conversationId, let sharedMessageId, let storefront):
                quantities = [:]
                onOpenRequest?(conversationId, sharedMessageId, storefront)
            case .conversation(let type, _):
                toast = viewModel.errorMessage
                onOpenConversation?(type)
            case nil:
                toast = viewModel.errorMessage
            }
        }
    }

    private func startConversation() {
        Task {
            if let type = await viewModel.startConversation() { onOpenConversation?(type) }
        }
    }

    private func call() {
        guard let phone = viewModel.storefront?.business.phone,
              let url = URL(string: "tel:\(phone.filter { !$0.isWhitespace })") else { return }
        openURL(url)
    }

    private func directions(_ location: BusinessLocation) {
        let query = [location.addressLine, location.city ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "maps://?q=\(encoded)") else { return }
        openURL(url)
    }
}

// MARK: - Products

/// « Produits · Prix indicatifs »: the first place's catalog. Each row has a 60 pt photo, the
/// name and price, and a control that grows from « + » (36 pt) into « − qty + » (110 pt).
private struct StorefrontProducts: View {

    @StateObject private var viewModel: CatalogViewModel
    @Binding var quantities: [String: Int]
    @Binding var prices: [String: CatalogPrice]
    let onOpenProduct: (CatalogProduct, String) -> Void

    init(viewModel: CatalogViewModel, quantities: Binding<[String: Int]>, prices: Binding<[String: CatalogPrice]>,
         onOpenProduct: @escaping (CatalogProduct, String) -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _quantities = quantities
        _prices = prices
        self.onOpenProduct = onOpenProduct
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.products.isEmpty {
                HStack {
                    Text(BusinessStrings.productsSection)
                    Spacer()
                    if viewModel.showsPrices { Text(BusinessStrings.indicativePrices) }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
                .padding(.horizontal, 4)
                .padding(.top, 18)
                .padding(.bottom, 2)
                ForEach(Array(viewModel.products.enumerated()), id: \.element.id) { index, product in
                    if index > 0 { Rectangle().fill(ChatColors.separator.opacity(0.5)).frame(height: 1) }
                    row(product)
                        .task { await viewModel.loadMoreIfNeeded(current: product) }
                }
            }
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.offers) { _, offers in
            prices = offers.compactMapValues(\.displayedPrice)
        }
    }

    private func row(_ product: CatalogProduct) -> some View {
        let qty = quantities[product.productRef] ?? 0
        return HStack(spacing: 12) {
            photo(product)
            Button { onOpenProduct(product, viewModel.provider?.code ?? "") } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(product.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ChatColors.primaryText)
                        .lineLimit(1)
                    if viewModel.showsPrices, let price = viewModel.offers[product.productRef]?.displayedPrice ?? product.referencePrice {
                        Text(PriceText.string(price))
                            .font(.system(size: 14).monospacedDigit())
                            .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(ScaleButtonStyle())
            stepper(product, qty: qty)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 10)
    }

    private func photo(_ product: CatalogProduct) -> some View {
        let placeholder = Image(systemName: "shippingbox")
            .foregroundStyle(ChatColors.primary)
            .frame(width: 60, height: 60)
            .background(ChatColors.primary.opacity(0.14))
        return Group {
            if let url = (product.imageURL ?? product.media.first?.url).flatMap(URL.init(string:)) {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else {
                placeholder
            }
        }
        .frame(width: 60, height: 60)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityHidden(true)
    }

    /// 36 pt « + »; with a quantity the capsule widens to 110 pt (0.4 s) and « − » and the count
    /// fade and scale in; the count rolls on each change.
    private func stepper(_ product: CatalogProduct, qty: Int) -> some View {
        HStack(spacing: 0) {
            if qty > 0 {
                Button { set(product, qty - 1) } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(BusinessStrings.decreaseQuantity)
                .transition(.opacity.combined(with: .scale(scale: 0.5)))
                Text("\(qty)")
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ChatColors.primary)
                    .frame(minWidth: 26)
                    .contentTransition(.numericText(value: Double(qty)))
                    .transition(.opacity.combined(with: .scale(scale: 0.5)))
            }
            Button { set(product, qty + 1) } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(ChatColors.primary))
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel(BusinessStrings.addOne(product.title))
        }
        .frame(width: qty > 0 ? 110 : 36, height: 36, alignment: .trailing)
        .background(Capsule().fill(ChatColors.primary.opacity(qty > 0 ? 0.1 : 0)))
        .clipShape(Capsule())
        .animation(.businessEase(0.4), value: qty > 0)
        .animation(.businessEase(0.34), value: qty)
    }

    private func set(_ product: CatalogProduct, _ value: Int) {
        quantities[product.productRef] = max(0, min(value, CartRules.quantityRange.upperBound))
    }
}

// MARK: - Place sheet

/// A place, as a sheet over the storefront: name and status, the address, then « Appeler » and
/// « Itinéraire ».
private struct LocationSheet: View {
    let location: BusinessLocation
    let phone: String?
    let onCall: () -> Void
    let onDirections: (BusinessLocation) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 24))
                    .foregroundStyle(ChatColors.primary)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 0) {
                    Text(location.name)
                        .font(.appTitle3)
                        .foregroundStyle(ChatColors.primaryText)
                    if let status = location.hours?.status {
                        Text(BusinessStrings.hoursStatus(status))
                            .font(.system(size: 14, weight: status.uppercased() == "OPEN" ? .medium : .regular))
                            .foregroundStyle(status.uppercased() == "OPEN" ? ChatColors.primary : ChatColors.secondaryText)
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 14)

            HStack(alignment: .top, spacing: 12) {
                Text(BusinessStrings.address)
                    .foregroundStyle(ChatColors.secondaryText)
                    .frame(width: 84, alignment: .leading)
                Text([location.addressLine, location.city ?? ""].filter { !$0.isEmpty }.joined(separator: ", "))
                    .foregroundStyle(ChatColors.primaryText)
                Spacer(minLength: 0)
            }
            .font(.system(size: 15))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous))

            HStack(spacing: 10) {
                Button(action: onCall) {
                    Label(BusinessStrings.call, systemImage: "phone")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Capsule().fill(ChatColors.cardBackground))
                        .overlay(Capsule().strokeBorder(AppColors.chipBorder, lineWidth: 1.5))
                }
                .buttonStyle(ScaleButtonStyle())
                .disabled(phone?.isEmpty != false)
                .opacity(phone?.isEmpty != false ? 0.4 : 1)

                BusinessPrimaryButton(title: BusinessStrings.directions, icon: "location.north.line") {
                    onDirections(location)
                }
                .layoutPriority(1)
            }
            .padding(.top, 14)
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }
}

private extension View {
    /// One of the bar's two stacked buttons: shown, or faded 12 pt down and out of reach.
    func layer(visible: Bool) -> some View {
        opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 12)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}
